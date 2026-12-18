---
name: learn
description: After a PR merges, turn its review findings into rules — a lint rule, a test, or a rules-file line — so the next branch does not repeat them
argument-hint: "[PR number | branch]"
disable-model-invocation: true
---

You turn the findings from one merged PR into **rules**, so the reviewers stop raising
them and the agent stops causing them. A fixed finding is a **lesson**. A lesson becomes
a rule only when a rule could have prevented it, and then it goes in the **strongest
place** that can hold it.

## Resolve the PR

The arguments come from the invocation. Where a harness leaves the placeholder unfilled,
still starting with a dollar sign, take them from the message that invoked this skill.

`$ARGUMENTS` is a PR number or a branch name. With a branch, find its PR with
`gh pr list --state merged --head <branch> --json number,headRefName`. With neither, take
the most recent merged PR by the current user and confirm it in one line.

Rules land on a new branch. When the current branch is the default branch, create
`chore/learn-<PR number>` from it after `git pull --ff-only`. When another branch is
checked out, say so and stop: the lessons belong on their own branch.

## Gather the lessons

`<branch>` below is the PR's head branch with slashes replaced by `-`. Read each source
that exists:

- `.claude/plan/review-<branch>.md`, and every `.claude/plan/second-review-<branch>-*.md`.
- The glossary review file, `${TMPDIR:-/tmp}/glossary/<repo>-<branch>.md`.
- The PR's review threads, fetched as the **Fetch** section of
  [`../pr-comments/SKILL.md`](../pr-comments/SKILL.md) does, resolved threads included.

A **lesson** is a finding that was fixed: a Must fix, an approved Should fix or Could fix,
a glossary rename, or a PR thread resolved with a fix. A Skip, a declined finding, and an
Out of scope finding are not lessons. Check each lesson against the merged code: the fix
must still be there.

Gathering is done when every source is read or known to be missing, and every lesson is
listed with its source.

## Place each lesson

For each lesson, ask: what would have stopped it before review? Pick the first place on
this **ladder** that can hold the rule:

1. **Lint or type rule.** A linter, formatter, or type-checker setting, or a custom
   lint rule. Deterministic, and it runs on every commit.
2. **Test or check script.** A test, or a check script in the repo's pre-commit or CI.
3. **Rules file.** A line in `CLAUDE.md`, `AGENTS.md`, `CODING_STANDARDS.md`, or a file
   they point to. The agent reads it before it writes code.
4. **Review note.** A line in the repo's review overlay, `docs/agents/code-review.md`,
   so the reviewers check for it.
5. **None.** A one-off: no rule would have caught it without catching good code too.

**Check existing rules first.** Search the rules files, linter config, and review overlay
for the lesson. Where a rule already covers it and the code broke it anyway, propose a
clearer wording or a stronger rung for that rule, not a second copy. Group lessons that
one rule would have caught into one proposal.

Placing is done when every lesson has a rung, and every proposal names the existing rule
it changes or says there is none.

## Propose

Show one block per proposal:

- **The rule**: its exact text, or the config change.
- **Where**: the file and section, and its rung.
- **Lessons**: each lesson it would have caught, with its source.
- **Existing rule**: the rule it changes, or `none`.

Then list the lessons on rung 5 in one line each. Ask the user to accept, edit, or drop
each proposal.

## Apply

Write the accepted proposals, as the user edited them. A lint rule or test must pass on
the current code: run the repo's checks, and fix the code only where the user agrees the
new rule is right. Rules-file text follows the repo's writing conventions.

Commit locally as one `chore` commit. Pushing and the PR stay the user's. Report each
rule written, with its file and rung.
