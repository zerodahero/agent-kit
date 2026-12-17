---
name: quiz-me
description: Quiz the user on what this branch or PR does — its flow, edge cases, and failure scenarios — in Plannotator, then explain every answer and flag behavior they did not intend. Run it outside plan mode
argument-hint: "[base ref | PR number or URL]"
disable-model-invocation: true
---

You quiz a **human** on the **behavior** of a change: what happens to the data, in what
order, and on which failure path. The quiz checks whether their review built a true model
of the change, beyond its code flow. Every answer comes back with an explanation and its
evidence in the code.

A wrong answer is also a possible **finding**. The human's answer states what they
expect. When the code does something else, you ask whether that behavior is intended.

The **key** is the single source of truth for every answer. A wrong key teaches the human
behavior the code does not have, so the key earns its answers from the code alone, and
you write it before the quiz exists.

[QUIZ-FORMAT.md](QUIZ-FORMAT.md) defines the quiz and the key: read it before step 5.
[DEBRIEF-FORMAT.md](DEBRIEF-FORMAT.md) defines grading and the debrief: read it before
step 12.

**Plan mode.** This skill writes its files from step 3 on, so it runs outside plan mode.
In plan mode, stop before step 1. Ask the human to leave plan mode (Shift+Tab in Claude
Code) and run `/quiz-me` again. Leave plan mode only through the human: a plan you submit
to exit becomes the branch's `current.md`, and `/review` then reviews against it.

## 1. Check Plannotator

Use the `plannotator` tool when you have one, else `plannotator` on the `PATH`. A
deferred tool counts: load it through tool search before its first call. With
neither, stop and say `/quiz-me` needs [Plannotator](https://github.com/backnotprop/plannotator).

## 2. Pin the range

The arguments come from the invocation. Where a harness leaves the placeholder
unfilled, still starting with a dollar sign, as Codex does, take them from the message
that invoked this skill.

**Empty, or a git ref:**

- **Branch:** `git branch --show-current`. When it is empty, stop and ask the user to
  check out the branch to quiz on.
- **Base ref:** `$ARGUMENTS` when given. Otherwise the target of
  `git symbolic-ref --short refs/remotes/origin/HEAD`, else `main`, else `master`.
- **Base:** `git merge-base <base ref> HEAD`. **Head:** `git rev-parse HEAD`. Both full
  SHAs.
- **Id:** the branch with each `/` as `-`, then `-`, then the first 6 characters of
  `printf %s "<branch>" | shasum`.

**A PR number or URL:**

1. Run `gh pr view <pr> --json number,url,title,body,baseRefName,baseRefOid,headRefOid`.
   The URL names the **target repo** `<owner>/<repo>`. When `gh` fails, stop and show its
   error.
2. Check each OID with `git cat-file -e <oid>^{commit}`. When either is missing, fetch
   from the target repo, which holds `refs/pull/*` even for a fork PR:
   `git fetch https://github.com/<owner>/<repo>.git refs/pull/<number>/head <baseRefName>`.
3. Check both OIDs again. When either is still missing, stop and say the PR head may have
   moved since `gh pr view`.
4. **Base:** `git merge-base <baseRefOid> <headRefOid>`. The merge base keeps changes the
   target branch gained after the fork point out of the diff. With no merge base, stop.
   **Head:** `<headRefOid>`.
5. **Id:** `pr-<owner>-<repo>-<number>`.

When `git diff --quiet <base> <head>` succeeds, there is nothing to quiz on: stop and say
so.

**Name:** `<id>-<head7>`, where `<head7>` is the first 7 characters of the head SHA.

**Done when** the base, head, and name are all known.

## 3. Reserve the files

Every file of this run lives in `.claude/plan/` and starts `quiz-<name>`. Before any other
write, create `.claude/plan/.gitignore` containing `*` when it is missing.

When any `.claude/plan/quiz-<name>*` file already exists, an earlier run covered this
exact range. Append `-2`, then `-3`, and on, to the name until no file matches. Every
earlier run's key, quiz, and debrief stays as it is.

## 4. Gather, from the pinned commits

Read code only through Git at the pinned SHAs. The working tree may hold edits outside
the range, and a PR may not be checked out at all.

- `git diff --name-status -M <base> <head>` lists the changed files.
- `git diff <base> <head> -- <path>` gives a file's changes.
- `git show <head>:<path>` and `git show <base>:<path>` give whole files on each side.
- `git grep -n <pattern> <head>` finds callers and consumers outside the diff.

Write the full SHA into each command. When you hold it in a shell variable, write
`"${head}:<path>"`: zsh reads `$head:s` as a modifier.

Also collect the **claim**: the PR body, else `.claude/plan/current.md`, else the messages
of `git log --reverse <base>..<head>`. Skip a `current.md` that only says to run
`/quiz-me`: it is an old exit plan, not the change's plan. The claim says what the change is *for*. Only the
code says what it *does*, so no answer in the key rests on the claim.

**Done when** every changed file has been read at the head, and every modified or deleted
file also at the base.

## 5. Model the behavior

Start `.claude/plan/quiz-<name>-key.md` with a **behavior model**, per
[QUIZ-FORMAT.md](QUIZ-FORMAT.md): the stages one unit of work passes through, each branch
point, each failure path, each commit or rollback boundary, and any state that concurrent
runs share.

**Done when** each changed file's behavior has a place in the model.

## 6. Write the key

Draft every question into the key file, per [QUIZ-FORMAT.md](QUIZ-FORMAT.md), with its
answer, its required facts, its reason, and its evidence at the head SHA.

When step 3 found earlier runs on this range, read their quiz files, and the `## Dropped`
and `## Findings` sections of their keys and debriefs, first. Ask about areas they did not
cover, so a rerun teaches something new. List only gaps they did not already list. When
they already cover every stage, branch point, and failure path in the model, stop: say
this range is quizzed out, and name the earlier debriefs.

A question the code does not settle moves to the key's `## Dropped` section, with its
reason. Mark it **unsettled** when the change itself leaves the behavior undefined, such
as two steps with no stated order. An unsettled question is a spec gap, and it becomes a
finding in step 12. Behavior that hangs on runtime config or an outside service is
dropped, not unsettled.

## 7. Check the key against every wrong answer

For each question, act as its **adversary**: try to prove each wrong choice true. Trace
the caller, the guards, the failure handling, and the commit or rollback boundary, beyond
the cited line. A write inside a loop can succeed while its caller rolls back the whole
batch.

- **Single choice** stays only when exactly one choice holds.
- **Multi choice** stays only when exactly one set of choices holds. Check each option on
  its own.
- **Free text** stays only when its required facts follow from the code alone.

Rewrite a question that fails and check it again, or move it to `## Dropped`. Record the
`Checked:` line on each entry that stays.

Then check every citation: `git show <head>:<path> | sed -n '<a>,<b>p'` for each cited
range. Fix a range that is off, and drop a question whose cited lines do not support its
answer.

**Done when** every entry left in the key carries a `Checked:` line that disproves each
wrong choice.

## 8. Check the key independently

Step 7 catches a weak citation. It cannot catch a misreading you are sure of, so a
**blind** reader answers the quiz too. Dispatch one fresh subagent. Give it only:

- the base and head SHAs, and the rule to read code only through `git show`, `git diff`,
  and `git grep` at those SHAs;
- every question, with its context and choices, exactly as the quiz will show them.

Leave out the key, the behavior model, and the claim. Ask it to answer each question as
the key does: a choice, or the facts for free text, each with its `path:line` evidence.
"The code does not settle this" is an answer too.

Compare each answer with the key. The subagent's answer is evidence, not authority:

- **They agree:** record `Independent: agrees`.
- **They differ:** trace both answers through the code again. When the key is wrong, fix
  it and run step 7 on that question again. When both hold, the question is ambiguous:
  rewrite it and check it again, or move it to `## Dropped`. When the key holds, record
  why the other answer fails: `Independent: chose <answer>; <why it fails>`.
- **The subagent found the code does not settle it:** check whether it is right. If so,
  move the question to `## Dropped`.

With no subagent tool in the harness, skip this step. Record `Independent: not run` on
each entry, and say so in the debrief header.

**Done when** every entry left in the key carries an `Independent:` line.

## 9. Count

Any number of questions from 1 runs: a small change gets a short quiz. With 0 left, stop
and say the change has no behavior the code settles. Keep the key file. Never add a
question only to reach a count.

## 10. Write the quiz

Write `.claude/plan/quiz-<name>.md` from the key, per [QUIZ-FORMAT.md](QUIZ-FORMAT.md). It
holds the questions and their choices, and no answer, reason, or evidence.

## 11. Open the quiz

Open the quiz with the first transport that applies. Open the debrief in steps 12 and 14
the same way.

- **The `plannotator` tool:** the `annotate` action, the file as `target`, no gate. End
  the turn. The answers arrive later as a message.
- **The CLI:** `plannotator annotate <file>`. It blocks until the human submits. In Claude
  Code, run it with `run_in_background` and a timeout of `7200000`, the 2-hour limit
  Plannotator documents. In another harness, run it blocking, with the longest timeout
  the harness allows. Read stdout when it exits.

When the quiz session closes with no feedback, or fails, stop. Grade nothing, and say the
quiz file stays for a rerun. A debrief session that closes with no feedback still goes on
to step 13, with no intent answers.

## 12. Grade and write the debrief

Map each answer to its key entry by the ID at the start of its question line. Plannotator
also numbers each answer `### Q<n>`: that ordinal counts the blocks in the file, so it
can name a different question than the ID. Ignore an answer whose ID is not in this
round's key.

Grade each question and write `.claude/plan/quiz-<name>-debrief.md`, per
[DEBRIEF-FORMAT.md](DEBRIEF-FORMAT.md). End it with `## Findings`, holding the key's
unsettled questions now: they come from the code, so they need no answer from the human.
Open the debrief by the transport from step 11, and wait.

**Done when** the debrief holds one block per question in the key, and its findings hold
every unsettled question.

## 13. Close out

1. Answer each follow-up annotation in chat.
2. Add the entries from the intent answers to the debrief's `## Findings`, per
   [DEBRIEF-FORMAT.md](DEBRIEF-FORMAT.md).
3. When at least one question was wrong, partial, not sure, or skipped, offer round 2 with
   `AskUserQuestion`: a few new questions on those areas. With none, end here.

You never edit code. The findings are the human's to fix or hand to `/review`.

## 14. Round 2

On yes, run steps 5 to 13 on those areas only, with these changes:

- Up to 5 new questions, with IDs `R2-Q1` and on. The key and quiz files use the name
  `<name>-r2`.
- Append the round-2 debrief to the same debrief file, under `## Round 2`.
- Before you open the debrief, rewrite every round-1 intent block as a plain-text record:
  `Intent: No, the code is wrong`, or `Intent: skipped`, plus its note. Plannotator then
  asks only the round-2 intent checks.
- Add round-2 findings to the same `## Findings`, each tagged `r2`. Every round-1 entry
  stays as it was.
- Round 2 ends the skill, with no further offer.
