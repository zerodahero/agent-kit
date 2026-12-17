---
name: pr-comments
description: Triage a PR's open review comments into review's buckets, fix the must-fix ones, then reply and resolve once you push
argument-hint: "[PR number]"
disable-model-invocation: true
---

You triage the open review comments on a pull request, from people and from bot
reviewers alike, into the buckets the `review` skill uses. A review comment is a
**claim**, not a finding: it becomes a finding only once the code confirms it.

## Resolve the PR

The arguments come from the invocation. Where a harness leaves the placeholder unfilled,
still starting with a dollar sign, take them from the message that invoked this skill.

`$ARGUMENTS` is the PR number. Where it is empty, resolve the PR for the current branch
with `gh pr view --json number,headRefName`.

Compare the PR's `headRefName` to `git branch --show-current`. Where they differ, say so
in one line and stop: judging a comment means reading the code it points at, and the
wrong branch is checked out.

## Fetch

Threads, review bodies, and PR comments in one call:

```bash
gh api graphql -F owner='{owner}' -F repo='{repo}' -F pr=<number> -f query='
query($owner:String!,$repo:String!,$pr:Int!){
  repository(owner:$owner,name:$repo){ pullRequest(number:$pr){
    headRefName
    comments(last:30){ nodes{ author{login} body createdAt } }
    reviews(last:20){ nodes{ author{login} state body submittedAt } }
    reviewThreads(first:50){ nodes{
      id isResolved isOutdated path line originalLine
      comments(first:10){ nodes{ author{login} body createdAt } }
    } }
  } }
}'
```

`gh pr view --comments` returns only the top-level bodies, so the inline threads, where
most feedback lives, need GraphQL.

Carry forward every thread with `isResolved: false`, and every review body or PR comment
that makes a substantive claim. A resolved thread is settled; leave it alone.

A PR comment can hold findings a bot could not anchor to a line, such as a "comments
outside the diff" section. Judge each one like a thread, keyed to the `path:line` it
names.

Fetching is done when every open thread and every substantive comment is listed.

## Judge each claim

Work one claim at a time:

1. **Read the code at `path:line` as it stands now.** An `isOutdated: true` thread
   points at a line that has moved, and a bot comment can be several pushes old. Locate
   the code by the comment's quote or symbol, not its line number.
2. **Check the claim against the repo's rules files**: `CLAUDE.md`, `AGENTS.md`,
   `CODING_STANDARDS.md`, `CONTRIBUTING.md`, and `docs/agents/code-review.md`, whichever
   exist. They outrank a reviewer's general preference. A comment asking for something
   this repo does the other way on purpose is answered by naming the rule.
3. **Bucket it** by the **Triage** section of [`../review/SKILL.md`](../review/SKILL.md),
   with these PR-specific readings:
   - A claim the code refutes goes to **Skip**: a stale line, a misread, or a rule this
     repo sets the other way.
   - A claim that holds but is a product or taste decision goes to **Should fix**, with
     the decision stated as its proposed fix.
   - A claim that holds but is its own work goes to **Out of scope**.

Each bucket names its evidence in a clause: the line you read, the rule you cite, or the
test that already covers it. **Skip** is an ordinary outcome. A run where every claim lands
in a fix bucket means step 1 was skipped; a bot that files many comments earns each
verdict on the code, as a person does.

Judging is done when every carried claim sits in exactly one bucket with its evidence.

## Fix the Must fix findings

Fix them as one fix batch, by [`../review/FIX-BATCH.md`](../review/FIX-BATCH.md), before
you render. With no Must fix findings, skip this step.

## Output

Render by [`../review/TRIAGE-FORMAT.md`](../review/TRIAGE-FORMAT.md), with these changes:

- **The range line** is `PR #<number> · <open threads> open threads · <comments> comments`.
- **The source tag** is the comment author's login, or `both` when two reviewers raised
  the same claim.
- **Severity** is your judgement of the claim's impact; reviewers on a PR rarely give one.
- There is no cross-file checks line.

Then act on the user's decisions as `review`'s **Act on the user's decisions** section
says.

## Reply and resolve

`git push` stays the user's. Reply and resolve only after the user confirms the fixes are
pushed: a thread resolved against an unpushed fix tells the reviewer something untrue.

Then, on the user's go-ahead, for each thread:

```bash
gh api graphql -f threadId='<thread id>' -f body='<reply>' -f query='
mutation($threadId:ID!,$body:String!){
  addPullRequestReviewThreadReply(input:{pullRequestReviewThreadId:$threadId,body:$body}){
    comment{ url }
  }
}'

gh api graphql -f threadId='<thread id>' -f query='
mutation($threadId:ID!){ resolveReviewThread(input:{threadId:$threadId}){ thread{ isResolved } } }'
```

- **A fixed finding** gets a reply naming the commit, and the thread is resolved.
- **A Skip** gets a reply saying why and stays open: the reviewer closes their own thread.
- **Out of scope** gets a reply naming the follow-up, and stays open.

Confirm the wording of every reply before you post it. A finding from a PR comment has no
thread to reply to or resolve: answer it with one PR comment that names the finding, via
`gh pr comment <number> --body '<reply>'`.
