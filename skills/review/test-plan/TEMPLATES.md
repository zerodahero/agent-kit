# Test plan templates

## Human template: `<feature>.korin`

Each `check` is one stretch of the journey or one edge screen. `action` says where to go
and what to do. `look` names what a person should judge: copy, visual hierarchy, the
feedback after an action, what draws the eye, whether an error or empty state helps the
user recover. Add `criteria` only when the person must confirm one specific thing.

The **Out of scope** comment is for reviewers of the file. The `note` lines are what the
person reads before the first gate. The `record` lines carry the known gaps into the
run's report.

Take the programs, the seed and teardown commands, and the sign-in command from the repo
reference.

````text
korin 1
title "<Feature>"
gates mutating
allow <program>, <program>

# Out of scope: the rules the tests own.
# - <rule>: <covering spec>

stage "Set up"
  gate "Seed <feature>'s fixtures on this worktree's stack?"
  note "<One paragraph: what changed, and what a person should look at.>"
  note "<The seeded account this journey uses, and what it owns.>"
  mutate <seed command> <feature>

stage "Journey as the <role>"
  read <sign-in command> <role>
  check "<What this stretch of the journey shows>"
    action "<Where to go and what to do, in a sentence or two.>"
    look "<What a person should judge here.>"
  check "Keyboard and a 320px viewport"
    action "<What to tab through and resize.>"
    look "<Focus, tab order, nothing clipped.>"

stage "Edge screens"
  check "<The fringe or unhappy-path state>"
    action "<How to reach it, in a sentence or two.>"
    look "<The judgement call: does the copy say what to do next, does the layout hold?>"

stage "Teardown"
  gate "Remove <feature>'s fixtures?"
  record "Not checked: <what no check covers, and why>"
  mutate <teardown command> <feature>
````

Journey checks run easiest → hardest. Teardown is required whenever the plan leaves
persistent changes: a plan-local seed, records the plan creates, env edits, or flag
overrides. Its deletes run in dependency order. Drop the seed and teardown steps when
the plan has no plan-local seed.

## Extended template: `<feature>.extended.md`

Every row stands alone: an agent may run any row without the others, so a row that
needs earlier state says how to reach it. The Expect column is checkable without taste:
a `data-testid`, visible text, an `aria-*` value, or a measurement such as
`document.documentElement.scrollWidth <= 320`. A row that needs a visual judgement
belongs in `<feature>.korin` instead.

````markdown
# <Feature>: extended

Extends `<feature>.korin` across users, tiers, flags, viewports, and data states.

## Setup

<The Set up stage's commands from `<feature>.korin` (`korin plan` lists them), plus
anything only these rows need.>

## Scenarios

| # | Sign in as | Tier / flags / settings | State | Go to | Expect |
|---|---|---|---|---|---|
| 1 | <role> | `<flag>` on | <data state> | <path> | `[data-testid=x]` visible, `aria-pressed=false` |

## Teardown

<The Teardown stage's commands from `<feature>.korin`, plus anything only these rows
changed.>
````
