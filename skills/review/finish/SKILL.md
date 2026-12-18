---
name: finish
description: Run the post-implementation passes on an approved plan — code review with a second reviewer, glossary check, test-plan decision, and PR description draft — then hand off once. Use when the implementation of an approved plan is done and its checks pass.
argument-hint: "[provider/model]"
---

You run the passes that follow an implementation, in order, and hand the user **one**
hand-off with every decision they need to make. The user may be away while you work, so
each pass runs to its decision point and holds there; nothing waits on the user until the
hand-off.

The passes live in sibling skills. `review` and `glossary` are user-invoked, so you read
their `SKILL.md` files and follow them, as if the user had typed the command with the
arguments given below. `test-plan` and `pr-description` you invoke as skills.

## Resolve the second model

The arguments come from the invocation. Where a harness leaves the placeholder unfilled,
still starting with a dollar sign, take them from the message that invoked this skill.

The **second model** is the first of these that is set: `$ARGUMENTS`, the
`ZERODAHERO_SECOND_MODEL` environment variable (`printenv ZERODAHERO_SECOND_MODEL`). With
neither, the review runs the primary reviewer alone. Say in one line which you used.

## Steps

1. **Checks.** Run the repo's checks (`hk check --all`, or the typecheck, lint, and test
   commands the repo defines) and commit the implementation. Done when the checks pass
   and the work is committed. On a failure you cannot fix, stop and report it: the
   reviews need working code.
2. **Code review.** Read [`../review/SKILL.md`](../review/SKILL.md) and follow it with
   the arguments `second <second model>`, or with no arguments when there is no second
   model. It fixes the Must fix findings unasked. Hold its rendered triage for the
   hand-off. Done when the Must fix batch is committed and the triage is ready.
3. **Glossary.** Read [`../glossary/SKILL.md`](../glossary/SKILL.md) and follow it through
   **Write the review file**, then hold. Its Review, Apply, and Record steps run after the
   hand-off, when the user is back to answer. Done when the review file is written, or
   the counts line says nothing is listed.
4. **Test plan.** Decide whether the change earns one, by the **Bar** step of the
   `test-plan` skill. A skip is the expected outcome for many changes: a trivial change,
   or one that tests, a type check, or a check in the PR description cover better.
   Invoke `test-plan` only when a person must *see* something. Otherwise write one line:
   why it was skipped, and what covers the change instead. Done when there is a test plan
   or a skip line.
5. **PR description.** Invoke the `pr-description` skill. Done when the draft is written.
6. **Hand-off.** Render the hand-off below.

Review runs before glossary so the Must fix batch and the renames never edit the same
lines at once.

## Hand-off

Lead with the one line the user needs first: how many decisions wait on them. Then one
section per pass, in step order, each omitted when it has nothing for the user:

- **Review**: the triage as `review` renders it, with the Must fix outcome lines.
- **Glossary**: the counts line and the review file path. The user answers it next, in
  Plannotator or through questions.
- **Test plan**: the `korin run` command and what each gate asks, or the skip line.
- **PR description**: the draft's path and its title.

End with one recommended next step, usually the review's Should fix decisions first,
since the glossary renames build on the fixed code.

Once the user answers, continue each pass where it held: `review`'s **Act on the user's
decisions**, then `glossary` from **Review**.
