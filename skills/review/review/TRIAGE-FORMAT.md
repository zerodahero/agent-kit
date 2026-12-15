# Triage format

````markdown
**2 must fix (committed 3f9c2ab), 1 should fix, 2 could fix, 1 out of scope, 2 skipped.** 🔴 1 · 🟡 3 · 🔵 2

Range: `main...HEAD` · Plan: `.claude/plan/004.md` · Overlay: `docs/agents/code-review.md` · Second reviews: opencode-gpt-5 (current), codex-o4 (stale) · Full report: `.claude/plan/review-zat-hire-form.md`

Cross-file checks: e2e locators clean, migrations present, docs anchors clean.

## Must fix (2) — 🔴 1 · 🔵 1

**M1** · 🔴 **High** · both · `src/hire/hire.controller.ts:41`

`createPosting` has `@Roles()` with no `RolesGuard` — the endpoint fails open. The
overlay's Authorization lens fixes the correction: add `@UseGuards(RolesGuard)`.

Fixed in 3f9c2ab.

**M2** · 🔵 **Low** · primary · `src/hire/Form.tsx:27`, `src/hire/SalaryField.tsx:12`

Explanatory comments in `HireForm` and `SalaryField`. CLAUDE.md "Do not comment the
code" fixes the correction: delete them.

Fixed in 3f9c2ab.

## Should fix (1) — 🟡 1

**S1** · 🟡 **Medium** · primary · `src/hire/salary.ts:3`

New behaviour with no test — nothing covers `toCents`, the dollars-to-cents conversion.

Proposed fix: add `salary.spec.ts` covering whole, fractional, and negative amounts.

## Could fix (2) — 🟡 1 · 🔵 1

**C1** · 🟡 **Medium** (was High: an admin-only page, and postings stay in the hundreds) · opencode-gpt-5 · `src/hire/hire.repository.ts:18`

Unbounded `findAll()` — no limit, and the table grows per posting.

Rejected part: "runs on every page load" — the controller caches it for five minutes.

**C2** · 🔵 **Low** · codex-o4 (stale: 2 commits since) · `src/hire/hire.service.ts:52`

`cnt` in `listPostings` abbreviates count. Name it `count`.

## Out of scope (1) — 🟡 1

**O1** · 🟡 **Medium** · primary · `src/workers/augment.py:88`

The `Worker` in `augment.py` uses the default retry policy for every activity. Its own
change.

## Skip (2)

- **X1** · opencode-gpt-5 · `src/workflows/ingest.py` — flagged `datetime.now()` as non-deterministic; it sits in the `fetch_postings` activity, not `run()`.
- **X2** · primary · `src/hire/Form.tsx` — claimed no test; covered by the `"submits salary"` test in `Form.spec.tsx`.

**Next:** approve S1's proposed fix — nothing else covers the conversion the form submits.
````

Rules for that shape:

- **Counts lead.** The verdict line carries the bucket counts and the severity totals,
  so the reader knows the shape before reading. Must fix carries its commit in
  parentheses, `(committed <short sha>)`, or why it has none, `(not committed: checks
  failed)`. Omit the Must fix count when the bucket is empty.
- **The range line** names the range, the plan, the overlay, and the full report path,
  writing `none` for a missing plan or overlay. It names the second reviews only when any
  merged, each marked `current` or `stale`, or `this run` for the one **Full with second**
  started. Where that one failed, the range line names it as `<reviewer> (failed)`. In **Second only**, it opens with the mode
  instead of the range, and the full report path is each second review's own file:
  `Second only: opencode-gpt-5 (current) · Earlier review: .claude/plan/review-zat-hire-form.md · Report: .claude/plan/second-review-zat-hire-form-opencode-gpt-5.md`.
- **In Second only, the source tag** is the reviewer's name, or `both` when the earlier
  review raised the same finding and it still stands.
- **Every finding carries an ID**: its bucket letter, then its position in that bucket.
  **M** must fix, **S** should fix, **C** could fix, **O** out of scope, **X** skip — the
  third Should fix finding is **S3**. Numbering restarts per bucket, and a rolled-up finding takes one
  ID. Name findings by ID in the Next line and the follow-up.
- **Every finding carries its source** after the severity: `both`, `primary`, or the
  second reviewer's name, with its stale note when it has one.
- **A finding is flush-left blocks, never a list item** — the ID line (ID, severity,
  source, location), then the prose, then any outcome, `Proposed fix:`, or `Rejected
  part:` line. A blank line separates each block, and a blank line ends the finding. The
  terminal renders list items tight and drops their indentation, which runs one finding
  into the next; flush-left blocks keep their spacing. Skip findings are the exception: one-line `-` items on consecutive
  lines.
- **A Must fix finding** adds an outcome line after its prose, from
  [FIX-BATCH.md](FIX-BATCH.md): `Fixed in <short sha>.`, `Not committed: <reason>.`, or
  `Not fixed: <reason>.` Its prose names the rule, test, or invariant that fixed the
  correction.
- **A Should fix finding** adds `Proposed fix: <one line>` after its prose: the fix you
  make when the user approves it.
- **The location** is `path:line`, the line in the working tree as you render, so the
  user can click through to it. Find the line yourself, from the reviewer's snippet;
  reviewer line numbers may have moved. The prose names the symbol the finding is in: the
  function, class, or test. A finding about something missing points at the changed
  lines that need it; a systemic finding with no single site takes the path alone. The
  triage quotes no code: the location carries the user to it.
- **A rolled-up finding** lists every `path:line` on its ID line.
- **Severity is 🔴 High, 🟡 Medium, 🔵 Low**, carried over from the reviewers. Each bucket
  heading ends in its own severity mix, omitting any severity it has none of.
- **A changed severity** carries the reviewer's severity and your reason after it, on the
  ID line: `🟡 **Medium** (was High: <reason>)`. Change it only when you judge the impact
  differently. Counts and headings use the new severity.
- **A partly valid finding** states only its valid part in the prose. A block after the
  prose names what you rejected: `Rejected part: <the claim> — <why it is
  wrong>`.
- **The index.** When more than 8 findings sit outside Skip, put an index between the
  cross-file checks line and the first bucket: one `-` line per finding, in bucket
  order, on consecutive lines, as `- **M1** · 🔴 · both · <the finding's first sentence>`.
  Skip stays out of the index.
- **Skip is one line each**, reason in a clause, under a heading carrying the count.
  Skip takes no severity dots — an invalid finding has no meaningful severity ; its reason
  names code by symbol or test name.
- **Omit an empty bucket entirely.** Never print a "none" line.
- **No emoji beyond the three severity dots.** Nothing decorative, no section icons.
- **One recommended next step**, not a menu, naming a Should fix or Could fix ID for the
  user to decide, or a failed Must fix to look at. Recommend, do not hedge.
