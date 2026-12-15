# Anchor format

The **anchor** is a locked block at the top of the plan, under its title. It records
what the user and the author agreed before the plan existed, so the author and the
reviewer measure direction against it and never against each other. The user alone
decides what it holds. The author may fix its wording, by the rules under Versions.

## Template

```markdown
## Anchor v1 (locked: the user decides)

Purpose: <one sentence>

Risk: <what failure costs here, such as "internal tooling, a human watches every run">

| # | Item | Kind | Load-bearing | Source |
|---|---|---|---|---|
| A1 | Import runs as a Temporal workflow, one activity per row batch | architecture | yes | agreed |
| A2 | New `benefit_import` table; `benefit` schema unchanged | data model | yes | you |
| A3 | Partial failure keeps good rows and reports bad ones | behaviour | no | inferred |

Non-goals: N1 an import UI · N2 dedupe against existing benefits
```

Keep the heading shape `## Anchor v<K> (locked: the user decides)`. `ledger.py init`
reads the version from it.

## Fields

- **Purpose**: what the plan is for, in one sentence.
- **Risk**: what failure costs here. It sets how hard the reviewer grades. Without it,
  every round adds hardening.
- **Kind**: architecture, data model, external contract, scope boundary, behaviour, or
  constraint. The first four are load-bearing.
- **Load-bearing**: `yes` for an item whose change would change what the plan decides.
  The reviewer validates these items hardest. A finding that changes what any item
  decides, load-bearing or not, stops the review loop and goes to the user.
- **Source**: `you` (the user said it), `agreed` (the author proposed it, the user
  accepted), or `inferred` (nobody discussed it). Inferred items are where the user looks
  hardest.
- **Non-goals**: `N1`, `N2`, and on: work the plan leaves out on purpose.

The anchor is the plan's list of decisions. The plan body cites anchor IDs (`A3`) and
explains *how* each item is built, without a second list of the same choices.

## Versions

When the user edits the anchor, or answers an escalation in a way that changes what an
item decides, write the result as `Anchor v<K+1>` with a one-line changelog under its
heading. The new version supersedes every earlier one. Tell the reviewer in the next
round's instructions.

**Wording versions.** When a finding's shift is `wording`, the author rewrites the item
so it reads one way and still decides the same thing. The result is `Anchor v<K+1>`, with
a changelog line that starts `wording only:` and names each rewritten item. A wording
version keeps every item's decision, its Load-bearing and Source values, the Purpose and
Risk lines, and what each non-goal excludes. The reviewer checks it next round. A rewrite
the reviewer reads as a new decision goes to the user as a `direction` finding.
