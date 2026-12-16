# Debrief format

The **debrief** explains every answer, right or wrong, so a lucky guess still gets the
explanation. It asks the **intent check** wherever the human's model and the code
disagree, and it collects the **findings** at close-out.

## Grading

Plannotator returns each answer under its question as `Answer:`, `Other:`, free text in a
quote, or `Skipped`, plus any `Note:`. Give each question one label. Take the first row
that matches, top to bottom:

| Returned                                        | Label                                                                                       |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `Answer:` includes "I'm not sure"               | not sure                                                                                    |
| `Answer:` the key's choice                      | correct                                                                                     |
| `Answer:` another choice                        | wrong                                                                                       |
| Multi choice: "None of these" with another pick | wrong                                                                                       |
| Multi choice: the key's exact set               | correct                                                                                     |
| Multi choice: a set that overlaps the key's set | partial                                                                                     |
| Multi choice: a set with no overlap             | wrong                                                                                       |
| Free text, or `Other:` text on any question     | correct with every required fact, partial with some, wrong with none or a contradicting one |
| `Skipped`, or no answer for the ID              | skipped                                                                                     |

A `Note:` never changes the label. A note that shows doubt adds `low confidence` to the
block.

## Debrief file

`.claude/plan/quiz-<name>-debrief.md`. A header with the range and the score line, then
one block per question in quiz order.

````markdown
# Debrief: <name>

Range `<base7>..<head7>` · 6 of 8 correct · 1 partial · 1 not sure

## Q2 · When one record in a batch fails — partial

**Your answer:** records 1, 2, and 4 are saved.

**What happens:** records 1, 2, and 4 are saved, and the uploader gets a report that
lists record 3 with its validation error.

**Why:** each record commits on its own, and the report collects every failure before it
returns.

**Evidence:** `src/upload/batch.ts:17`, `src/upload/report.ts:30`

:::question
Q2 · Is this what you intended when one record in a batch fails?

If not, add a note with what it should do.

- [ ] Yes, I misread it
- [ ] No, the code is wrong
- [ ] Not sure — needs a look
:::
````

- **Heading:** the question ID, a short phrase naming its scenario, and its label, plus
  `low confidence` when a note showed doubt.
- **Intent question:** the ID, then one plain sentence that names the scenario:
  `Q6 · Is this what you intended when an approved fix was already made by hand?`
- **Why:** one or two sentences.
- **Intent check:** ends every block labelled wrong, partial, or not sure. A correct or
  skipped block has none: a skip states no expectation to check. A skipped question
  still counts toward round 2's areas.

## Findings

At close-out, add `## Findings` at the end of the debrief, from the intent answers:

- **One entry per "No, the code is wrong":** the question ID, the scenario, what the code
  does, the evidence, and the **intended behavior**.
- **A "Needs a look" list** for each "Not sure — needs a look", with the same fields.

The intended behavior comes only from an explicit intent note. Without one, write
`unknown — not stated`. A quiz answer is a prediction, so it never stands in for intent.

Round-2 entries carry an `r2` tag. End the section with one line: hand these to
`/review`, or fix them directly.

When no intent answer is "No" or "Not sure", the section says `None.`
