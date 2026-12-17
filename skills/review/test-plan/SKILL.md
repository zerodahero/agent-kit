---
name: test-plan
description: Write a manual QA plan under test-plans/ for a change whose look, feel, or behavior needs human judgement or a browser-agent run — setup or seed data, a multi-step flow, or several user, flag, or setting combinations.
---

A test plan is a one-shot QA script for one change, run on the local stack before
release and deleted once its release is live. Tests already proved the change
*correct*. The plan is for what tests cannot judge: does it look right, read right, and
feel right for each kind of user?

A plan is a directory, `test-plans/<feature>/`, holding up to two documents for two
readers:

- **`<feature>.korin`**, for a human: a [korin](https://zerodahero.github.io/korin/)
  wizard that seeds the data behind a gate, then walks one `check` per thing a person
  must judge. The person marks each check pass, fail, or skip, and a fail opens a note
  box. It opens with the **journey**, one user's path through the common and happy paths.
  It then covers the **edge screens**, the fringe and unhappy-path states whose copy,
  layout, or feel still needs an eye.
- **`<feature>.extended.md`**, for an agent with a browser, and still runnable by a
  person. The same screens under every combination of user, tier, flag, viewport, and
  data state, wherever the expected result is observable without taste. It extends
  `<feature>.korin` and never repeats it. It stays markdown: a `check` needs a person at
  a terminal.

Scripts, seed SQL, and teardown SQL sit beside them, shared by both.

## The repo reference

Everything specific to one repo lives in its **repo reference**, `test-plans/REFERENCE.md`:
how the stack starts, ports and how to sign in as each role, seeded accounts, database
commands, seeding paths, env changes, email, flags, and time travel. Read it before the
Data step.

Where it is missing, draft it from the repo by [REFERENCE-TEMPLATE.md](REFERENCE-TEMPLATE.md),
show it to the user, and write it only once they confirm it. Every later plan in the repo
reuses it.

## Steps

1. **Bar.** Decide whether the change earns a plan. Skip it when the change is trivial,
   or when tests, a type check, or a check in the PR description cover it better. Unit
   and integration tests own correctness. Checks that need dev or prod cloud (WAF,
   alarms, deploys) go in the PR description. Done when you can name the surfaces a
   person must *see*, or you have told the user no plan is needed, why, and what covers
   the change instead.

2. **Inventory.** From the diff, list every user-facing surface × role × tier or flag ×
   state (empty, loading, error, 320px viewport). Route each item by who has to judge it:
   - **Human** (`<feature>.korin`): a person must judge it. That covers the main
     journey, and any fringe or unhappy-path screen where copy, layout, or feel is in
     question.
   - **Extended** (`<feature>.extended.md`): the expected result can be checked without
     taste (text, a `data-testid`, an `aria-*` value, no horizontal scroll), across a
     user, tier, flag, viewport, or data state.
   - **Tests**: a rule, race, permission, status code, or anything else a test could
     assert. Leave it out, and name the covering spec in the plan's **Out of scope**
     comment.

   Done when every changed route and component is routed.

3. **Data.** Give every human and extended item the data it needs:
   - First choice: extend the repo's dev seed, idempotently, so the stack already has it
     when it starts.
   - Only for states that would pollute a normal dev database (back-dated rows, broken
     records): `seed.sql` / `teardown.sql` in the plan directory, with IDs and emails on
     a prefix unique to the plan.

   Every plan-local SQL file and script is idempotent, so a re-run of the Set up or
   Teardown stage is safe. Done when no setup fixture is created by hand. This covers
   fixtures only: a step that creates a record because creating it is the thing under
   test (a sign-up, a new job) stays a check's `action`.

4. **Write `<feature>.korin`** from its template in [TEMPLATES.md](TEMPLATES.md). Done
   when every human item is a `check`, and no check asserts what a test could assert or
   an agent could observe.

5. **Write the extended plan**, when the inventory routed anything to it, from its
   template in [TEMPLATES.md](TEMPLATES.md). Done when every extended item has a row, and
   each row differs from `<feature>.korin` in user, tier, flag, viewport, or data state.

6. **Prove the plan.**
   - `korin check --format json <file>` prints `[]`, `korin plan <file>` reads as
     intended, and `korin fmt --check <file>` passes.
   - On this worktree's stack, run the Set up stage's commands once directly, then the
     Teardown stage's, then Set up again. You have no terminal for `korin run`. For each
     env change, confirm the running service sees the value.

   Done when korin is clean, every command exits 0, and every env value is live.

7. **Hand off.** Give the user `korin run test-plans/<feature>/<feature>.korin`, which
   stages change data, and what each `gate` asks. Their marks and notes land in the
   `## Checks` table of `.korin/runs/<run>/report.md`. Then offer to run the extended plan
   now with a browser, and wait for the answer.

## Reference

**Givens.** The reader has started the stack as the repo reference says, and CI and
pre-commit pass. A plan starts at the first thing to look at.

**korin in a plan.** The templates have the shape; korin's own skill has the full syntax.

- `allow` lists every program the wizard runs.
- `gates mutating`: Set up and Teardown ask y/N, and a check stage only pauses.
- One command per step, and each word is one argument. Work that needs a shell (a pipe,
  `$VAR`, a helper function) is a short `script mutate ./<name>.sh` beside the plan.
- Escape `{` and `}` in inline SQL as `\{` and `\}`, or move the SQL into a `.sql` file.
- Sign-in is the first step of each role's stage, with the sign-in command from the repo
  reference. A plan with two roles has a journey stage per role.
- A check whose claim needs an external dependency (a partner IdP, a real mail client)
  goes in its own stage, named for the dependency. Skipping that stage leaves its checks
  `not reached` in the report, so a partial run is reported honestly.
- To re-test one area: `korin run <file> --from "<stage>"`. During a run, `b` re-marks an
  earlier check.

**Env changes.** A container or process reads its env when it starts, so an edit after
the stack is up does not reach it. In Set up, every env edit is a `script mutate` step
followed by the restart command from the repo reference.

**Time travel.** Shift a stored timestamp by an interval
(`SET expires_at = expires_at - interval '2 hours'`) rather than setting an absolute
`now() - …`: a `timestamp without time zone` column is read in the server's local zone,
so an absolute value can land in the future.

**Self-contained.** A plan inlines all the setup it needs. Its two documents may refer to
each other, but neither names another plan. Plans are deleted on their own schedule, so
anything outside the directory may already be gone. The repo reference is the one
exception: plans read it, and copy from it.

**Size.** Set up fits on one screen. The journey stays at 5–8 checks. Each edge screen
earns its check by needing a person's judgement; one that only needs an observable check
moves to the extended plan. The extended plan has no size limit, but each row is one
combination.
