# Quiz and key format

The **quiz** is what the human answers in Plannotator. The **key** holds the answers and
their evidence, in its own file, so the quiz never shows them. Both use the same
question IDs.

## Questions test behavior

Ask what the change *does*: what happens next, what happens to a record with a bad
field, what a partly failed batch leaves behind, what two concurrent runs do. Name each
scenario in product terms, the way the human would describe it to a colleague.

Leave out the names of classes, functions, and files. A question about which function
does something tests recall of code, not of behavior. Name a thing only when the name is
part of the behavior: an API the change adds, or an artifact the user sees.

**A prompt or skill change has behavior too.** Its behavior is what the agent does: the
order of its steps, what it writes, when it asks, what it carries between runs. Model
those as the stages, branch points, and state. A named artifact the agent produces, such
as a report section or a fix batch, is part of that behavior, so name it.

## Tiers

| Tier      | Asks about                                          | Block               |
| --------- | --------------------------------------------------- | ------------------- |
| Flow      | What happens next, in what order                    | `:::question`       |
| Edge      | A missing field, a bad value, an empty input        | `:::question`       |
| Scenario  | A concrete case: "a batch of 4, record 3 fails"     | `:::question-text`  |
| Challenge | Concurrency, retries, partial failure across stages | `:::question-text`  |

Skip a tier the change does not have. Weight the quiz toward Edge and Scenario: they are
where a reviewer's model most often breaks.

**Multi choice is the exception.** A scenario may use `:::question-multi` only when its
outcome is a small set of discrete facts, such as which records are committed. Prefer
free text, since the listed options hint at the answer. Use at most one multi-choice
question per quiz.

## Count

About 8 questions, at most 12, scaled to how much behavior the change has, not to its
line count. A change with little behavior gets a short quiz, down to 1 question.

## Choices

- **Wrong choices are believable.** Draw each one from the base branch's behavior, a
  common pattern the code does not follow, or an adjacent stage's behavior.
- **The correct choice moves.** Its position varies across questions.
- **Every choice question ends with "I'm not sure".** On a multi-choice question, "None
  of these" comes just before it, so an empty correct set is an answer of its own.

## Quiz file

`.claude/plan/quiz-<name>.md`. A header, then the questions in tier order.

Every question line is its ID, then the question as one plain sentence, the way you
would ask it aloud: `Q6 · What happens when an approved fix was already made by hand?`
Ask about one behavior per question: a two-part question grades partial when the answer
covers one part. Split it into two questions instead.
Keep the sentence to about 20 words, so the list scans in Plannotator. The scenario's
details go in the context lines below it. The ID maps each answer back to its key entry. Round 2 uses `R2-Q1` and on. Ask what
*happens*: the intent check in the debrief asks what *should* happen.

````markdown
# Quiz: <name>

Range `<base7>..<head7>`. Pick a choice or type an answer. Add a note to any question
where you are guessing.

:::question
Q1 · What happens to an uploaded record whose customer does not exist?

A record arrives whose customer ID matches no customer.

- [ ] It is saved with no customer, and flagged for review
- [ ] It is rejected, and the batch goes on
- [ ] It is rejected, and the whole batch fails
- [ ] I'm not sure
:::

:::question-text
Q2 · When one record in a batch fails, what is saved, and what does the uploader see?

A batch of 4 records arrives. Records 1, 2, and 4 are valid. Record 3 fails validation.
:::
````

## Key file

`.claude/plan/quiz-<name>-key.md`. It opens with the behavior model, then one entry per
question.

````markdown
# Key: <name>

Range `<base40>..<head40>`.

## Behavior model

- **Stages:** upload → validate each record → save valid records → report.
- **Branch points:** an unknown customer rejects the record.
- **Failure paths:** a failed record is reported, and the batch goes on.
- **Commit boundary:** each record commits on its own.
- **Shared state:** none.

## Q1 · A record whose customer does not exist

- **Tier:** Edge
- **Question:** the question line and context, exactly as the quiz shows them.
- **Choices:** the choices, exactly as the quiz shows them.
- **Answer:** It is rejected, and the batch goes on
- **Required facts:** the record is not saved; the other records still save.
- **Reason:** validation rejects a record with no matching customer, and the loop moves to
  the next record.
- **Evidence:** `src/upload/validate.ts:42`, `src/upload/batch.ts:17`
- **Checked:**
  - Saved and flagged: no save path runs after a validation failure
    (`src/upload/batch.ts:19`).
  - Whole batch fails: the loop catches the error per record (`src/upload/batch.ts:21`).
- **Independent:** agrees
````

- **Answer** is the correct choice, the correct set for multi choice, or `free text` for
  a text question.
- **Required facts** are what a full answer states, for every question, so a typed
  `Other:` answer to a choice question can be graded as well as a text answer.
- **Evidence** cites `path:line` at the head SHA, with the path from the repo root, in
  the key and the debrief alike. A line that exists only at the base cites
  `base:path:line`.
- **Checked** has one line per wrong choice, saying why it is false. A free-text entry
  names the plausible wrong answers it ruled out.
- **Independent** records the blind reader's answer from step 8: `agrees`, the other
  answer and why it fails, or `not run`.

The key ends with `## Dropped`: one line per question the code did not settle, with the
reason. An unsettled one starts `Unsettled:` and names the gap, with the location of the
text that leaves it open:

```markdown
## Dropped

- Unsettled: when "Open a ticket" runs relative to the fix batch. The step list never
  orders it (`skills/review/review/SKILL.md:258-270`).
- Depends on the retry count set at deploy time.
```
