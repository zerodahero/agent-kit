---
name: pr-description
description: Draft a pull request title and description for this branch into .claude/plan/, from the plan, the commits, the review, and the test plan. Use when a branch is ready for a PR, or when the user asks for a PR description.
argument-hint: "[base ref]"
---

You draft the **PR draft**: a title and a description for this branch's pull request,
written to `.claude/plan/pr-<branch>.md`, where `<branch>` is
`git branch --show-current | tr / -`. You never push, open, or edit a PR. The user does
that, and edits the draft first.

When you write to `.claude/plan/`, create `.claude/plan/.gitignore` containing `*` if
that file is missing, so the folder never shows up in `git status`.

## Gather

The arguments come from the invocation. Where a harness leaves the placeholder unfilled,
still starting with a dollar sign, take them from the message that invoked this skill.

The base is `$ARGUMENTS`, else the merge-base with the default branch. Read each source
that exists:

- **The plan**: `.claude/plan/current.md`, or the plan approved in this session. Its
  Context says *why*.
- **The commits and diff**: `git log` and `git diff --stat` over `<base>...HEAD`. They say
  *what*.
- **The review**: `.claude/plan/review-<branch>.md` and the triage rendered in this
  session. Open Could fix and Out of scope findings become follow-ups.
- **The test plan**: `test-plans/<feature>/` from this branch, or the skip line `finish`
  wrote. Checks the test plan routed to the PR description (cloud, deploy, WAF, alarms)
  go under verification.
- **The PR template**: `.github/pull_request_template.md`, or the first file in
  `.github/PULL_REQUEST_TEMPLATE/`.

Gathering is done when each source above is read or known to be missing.

## Write

**The title** follows Conventional Commits, `<type>(<scope>): <summary>`, under 72
characters. The repo squash-merges, so the title becomes the commit on the default
branch: name the change, not the work done to reach it.

**The body** follows the PR template where one exists, filling each of its sections.
Without one, use these sections, and omit a section with nothing to say:

- **Why**: the problem, in two or three sentences from the plan's Context.
- **What changed**: one line per meaningful change, grouped by area. Leave out what the
  diff makes obvious.
- **How to verify**: the `korin run` command when there is a test plan, or the skip line;
  then every check that needs an environment the reviewer has and the agent lacks.
- **Follow-ups**: open Could fix and Out of scope findings, one line each.

End the body with the attribution line the session gives for PR descriptions, when it
gives one.

Write the draft as the title on the first line, a blank line, then the body. The user
copies each part from there.

## Report

Say the draft's path and its title in one line each. Where the draft is a rewrite of an
earlier one, name what changed in one line.
