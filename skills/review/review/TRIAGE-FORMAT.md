# Triage format

````markdown
**2 must fix (committed 3f9c2ab), 1 should fix, 2 could fix, 1 out of scope, 2 skipped.** 🔴 1 · 🟡 3 · 🔵 2

Range: `main...HEAD` · Plan: `.claude/plan/004.md` · Overlay: `docs/agents/code-review.md` · Second reviews: opencode-gpt-5 (current), codex-o4 (stale) · Full report: `.claude/plan/review-zat-hire-form.md`

Cross-file checks: e2e locators clean, migrations present, docs anchors clean.

## Must fix (2) — 🔴 1 · 🔵 1

**M1** · 🔴 **High** · both · `src/hire/hire.controller.ts`

`@Roles()` with no `RolesGuard` — the endpoint fails open. The overlay's Authorization
lens fixes the correction: add `@UseGuards(RolesGuard)`.

```ts
@Roles('hiringManager')
@Post('postings')
```

Fixed in 3f9c2ab.

**M2** · 🔵 **Low** · primary · `src/hire/Form.tsx`, `src/hire/SalaryField.tsx`

Explanatory comments. CLAUDE.md "Do not comment the code" fixes the correction: delete them.

`src/hire/Form.tsx`

```tsx
// reset the salary fields when the type changes
```

`src/hire/SalaryField.tsx`

```tsx
// the API wants cents, not dollars
```

Fixed in 3f9c2ab.

## Should fix (1) — 🟡 1

**S1** · 🟡 **Medium** · primary · `src/hire/salary.ts`

New behaviour with no test — nothing covers the dollars-to-cents conversion.

```ts
export function toCents(dollars: number): number {
```

Proposed fix: add `salary.spec.ts` covering whole, fractional, and negative amounts.

## Could fix (2) — 🟡 1 · 🔵 1

**C1** · 🟡 **Medium** (was High: an admin-only page, and postings stay in the hundreds) · opencode-gpt-5 · `src/hire/hire.repository.ts`

Unbounded `findAll()` — no limit, and the table grows per posting.

```ts
return this.db.selectFrom('hire_posting').selectAll().execute();
```

Rejected part: "runs on every page load" — the controller caches it for five minutes.

**C2** · 🔵 **Low** · codex-o4 (stale: 2 commits since) · `src/hire/hire.service.ts`

`cnt` abbreviates count. Name it `count`.

```ts
const cnt = postings.length;
```

## Out of scope (1) — 🟡 1

**O1** · 🟡 **Medium** · primary · `src/workers/augment.py`

Retry policy is default across this worker. Its own change.

```python
worker = Worker(client, task_queue=TASK_QUEUE, workflows=WORKFLOWS, activities=ACTIVITIES)
```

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
- **A finding is three flush-left blocks, never a list item** — the ID line (ID,
  severity, source, path), then the prose, then the snippet. A blank line separates each
  block, and a blank line ends the finding. The terminal renders list items tight and
  drops their indentation, which runs a snippet into the next finding; flush-left blocks
  keep their spacing. Skip findings are the exception: one-line `-` items on consecutive
  lines.
- **A Must fix finding** adds an outcome line after its snippet, from
  [FIX-BATCH.md](FIX-BATCH.md): `Fixed in <short sha>.`, `Not committed: <reason>.`, or
  `Not fixed: <reason>.` Its snippet is the code before the fix, and its prose names the
  rule, test, or invariant that fixed the correction.
- **A Should fix finding** adds `Proposed fix: <one line>` after its snippet: the fix you
  make when the user approves it.
- **A snippet** is the 1–3 lines a finding is about, copied verbatim into a fenced block
  with a language tag, trimmed with `…`. Locate code by path and snippet; a path carries no
  line number. A finding about something missing quotes the changed lines that need it; a
  systemic finding with no single site takes none.
- **A rolled-up finding** carries one snippet per location. Its path line lists every path;
  where the paths differ, each snippet's path sits on its own line above it.
- **Severity is 🔴 High, 🟡 Medium, 🔵 Low**, carried over from the reviewers. Each bucket
  heading ends in its own severity mix, omitting any severity it has none of.
- **A changed severity** carries the reviewer's severity and your reason after it, on the
  ID line: `🟡 **Medium** (was High: <reason>)`. Change it only when you judge the impact
  differently. Counts and headings use the new severity.
- **A partly valid finding** states only its valid part in the prose. A fourth block,
  after the snippet, names what you rejected: `Rejected part: <the claim> — <why it is
  wrong>`.
- **The index.** When more than 8 findings sit outside Skip, put an index between the
  cross-file checks line and the first bucket: one `-` line per finding, in bucket
  order, on consecutive lines, as `- **M1** · 🔴 · both · <the finding's first sentence>`.
  Skip stays out of the index.
- **Skip is one line each**, reason in a clause, under a heading carrying the count.
  Skip takes no severity dots — an invalid finding has no meaningful severity — and no
  snippet; its reason names code by symbol or test name.
- **Omit an empty bucket entirely.** Never print a "none" line.
- **No emoji beyond the three severity dots.** Nothing decorative, no section icons.
- **One recommended next step**, not a menu, naming a Should fix or Could fix ID for the
  user to decide, or a failed Must fix to look at. Recommend, do not hedge.
