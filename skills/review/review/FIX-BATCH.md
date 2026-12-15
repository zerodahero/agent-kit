# Fix batch

A **fix batch** is one set of findings you fix together and commit as one commit: the
Must fix findings after triage, or the Should fix and Could fix IDs one user answer
approved. Each batch runs every step below, in order. The batch is done when every
finding in it has an outcome line.

## 1. Snapshot

Before you edit, record `git status --porcelain`. A path with uncommitted changes is
**dirty**. Note whether `git diff --cached` is empty.

In a batch from a user answer, recheck each finding against the live code first: the
user may have edited it since the triage. A finding the code no longer shows gets
`Already fixed.` and leaves the batch.

## 2. Fix

Fix each finding, keeping each fix to the finding's sites. A rolled-up finding is fixed
only when every site is fixed. Otherwise it is **partial**.

## 3. Run the checks

Find the repo's checks in the commands `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`, or
`README.md` documents, `package.json` scripts, mise tasks, `hk.pkl`, and `Makefile`. Run
the routine local ones: lint, typecheck, tests, and the repo's pre-commit run. A task
whose description or docs say it calls a model or costs money is a paid task, such as an
eval; leave paid tasks to the user.

The result is one of:

- **passed**: every check you found ran and passed;
- **none defined**: no source above defines a check;
- **failed**: a check failed, timed out, or could not run.

## 4. Decide whether to commit

Commit only when all of these hold:

- the checks result is **passed** or **none defined**;
- every fix in the batch completed, with no partial fix;
- the fixes changed at least one file;
- `git diff --cached` was empty at the snapshot;
- no fix touched a dirty path;
- HEAD is on a branch that is not the default branch. Resolve the default branch from
  `git symbolic-ref --short refs/remotes/origin/HEAD`, with the `origin/` prefix
  stripped, and from nothing else: not the review base, not local branch names. Detached
  HEAD, or no `origin/HEAD`, means no commit.

Where any condition fails, go to step 6.

## 5. Stage and commit

1. **Build the patch.** Confirm `git diff` on each fixed path shows only this batch's
   edits. Save that diff to `.claude/plan/fix-batch-<branch>.patch`. Append each file the
   batch created with `git diff --no-index -- /dev/null <path>`, which exits 1 when it
   prints a diff. Every path the batch changed or created must appear in the patch. Where
   one is missing, go to step 6.
2. **Recheck the index.** Just before staging, `git diff --cached` must still be empty.
3. **Stage the patch** with `git apply --cached <patch>`. The index then holds exactly
   the patch, and any later edit to a fixed file stays unstaged.
4. **Verify the index.** The paths `git diff --cached --name-only` lists equal the paths
   the patch covers. For each path, the hunks of `git diff --cached -- <path>`, from its
   first `@@` line on, equal that path's hunks in the patch. Comparing per path makes the
   order of paths irrelevant.
5. **Commit**, following the repo's commit-message convention. With Conventional Commits:
   `fix: address review findings M1, M3`, with one body line per ID and its defect. Let
   every hook run. The commit stays local; the user pushes.

A failed step here, or a commit a hook rejects, goes to step 6.

## 6. Leave it uncommitted

The fixes stay in the working tree. Where this batch staged paths, unstage exactly those
with `git restore --staged <paths>`, leaving the rest of the index as it was.

## Outcome lines

Each finding in the batch ends with one line, after its snippet in the triage:

- `Fixed in <short sha>.`
- `Not committed: <reason>.` — the fix is in the working tree. The reason names the
  failed condition: `checks failed — <first failing check>`, `HEAD is on main`, `src/a.ts
  had uncommitted changes`.
- `Not fixed: <reason>.` — you could not make the fix. For a partial fix, name the sites
  you did change.
- `Already fixed.` — only in a batch from a user answer.
