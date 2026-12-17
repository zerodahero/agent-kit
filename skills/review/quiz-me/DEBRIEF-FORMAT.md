# Debrief format

The **debrief** explains every answer, right or wrong, so a lucky guess still gets the
explanation. It asks the **intent check** wherever the human's model and the code
disagree, and it collects the **findings** at close-out.

## Grading

Plannotator returns each answer under its question as `Answer:`, `Other:`, free text in a
quote, or `Skipped`, plus any `Note:`. Give each question one label. Take the first row
that matches, top to bottom:

| Returned                                           | Label                                                                                       |
| -------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `Answer:` includes "I'm not sure"                  | not sure                                                                                    |
| `Answer:` the key's choice                         | correct                                                                                     |
| `Answer:` another choice                           | wrong                                                                                       |
| Multi choice: "None of these" with another pick    | wrong                                                                                       |
| Multi choice: the key's exact set                  | correct                                                                                     |
| Multi choice: a set that overlaps the key's set    | partial                                                                                     |
| Multi choice: a set with no overlap                | wrong                                                                                       |
| Free text or `Other:` text that states no behavior | skipped                                                                                     |
| Free text, or `Other:` text on any question        | correct with every required fact, partial with some, wrong with none or a contradicting one |
| `Skipped`, or no answer for the ID                 | skipped                                                                                     |

Text that states no behavior grades as skipped: it states no expectation to check. That
covers "no idea", text off the topic, and a bare name, ID, or token with no outcome, such
as `O1`. An answer that names a behavior grades as written, however unlikely it sounds:
an exaggeration is still a prediction, and the intent check lets the human wave it off.

A required fact counts only when the answer states it as an outcome. A `Note:` never
changes the label. A note that shows doubt adds `low confidence` to the block.

## Debrief file

`.claude/plan/quiz-<name>-debrief.md`. A header with the range and the score line, then
one block per question in quiz order.

When step 8 did not run, the header adds a line: `The key had no independent check.`

The score line counts every label in this order: correct, partial, wrong, not sure,
skipped. Leave out a label with a count of 0.

````markdown
# Debrief: <name>

Range `<base7>..<head7>` · 5 of 8 correct · 1 partial · 1 wrong · 1 skipped

## Q2 · When one record in a batch fails — partial

**Your answer:** records 1, 2, and 4 are saved.

**What happens:** records 1, 2, and 4 are saved, and the uploader gets a report that
lists record 3 with its validation error.

**Why:** each record commits on its own, and the report collects every failure before it
returns.

**Evidence:** `src/upload/batch.ts:17`, `src/upload/report.ts:30`

:::question
Q2 · Is this the behavior you want when one record in a batch fails?

If not, add a note with what it should do.

- [ ] Yes, keep it
- [ ] No, the code is wrong
- [ ] Not sure — needs a look
:::
````

- **Heading:** the question ID, a short phrase naming its scenario, and its label, plus
  `low confidence` when a note showed doubt.
- **Intent question:** the ID, then one plain sentence that names the scenario:
  `Q6 · Is this the behavior you want when an approved fix was already made by hand?`
  It asks what the human wants, so it fits a not-sure answer too.
- **Why:** one or two sentences.
- **Intent check:** ends every block labelled wrong, partial, or not sure. A correct or
  skipped block has none: a skip states no expectation to check. A skipped question
  still counts toward round 2's areas.

## Findings

The debrief ends with `## Findings`, in two passes:

- **When you write the debrief:** the "Unsettled by the code" list. It comes from the
  code alone, so it survives a debrief closed without answers.
- **At close-out:** the entries from the intent answers.

The lists:

- **One entry per "No, the code is wrong":** the question ID, the scenario, what the code
  does, the evidence, and the **intended behavior**.
- **A "Needs a look" list** for each "Not sure — needs a look", with the same fields.
- **An "Unsettled by the code" list** for each unsettled question in the key's
  `## Dropped`: the gap, and the location of the text that leaves it open. No question
  was asked, so these carry no intended behavior.

The intended behavior comes only from an explicit intent note. Without one, write
`unknown — not stated`. A quiz answer is a prediction, so it never stands in for intent.

Round-2 entries carry an `r2` tag. End the section with one line: hand these to
`/review`, or fix them directly.

When all three lists are empty, the section says `None.`
