# Repo reference template

`test-plans/REFERENCE.md` holds what every test plan in one repo needs and no plan should
repeat. Draft it from the repo's own sources: the README, `CLAUDE.md` or `AGENTS.md`, the
task runner (`justfile`, mise tasks, `Makefile`, `package.json` scripts), compose files,
`.env.example`, and the dev seed. Write `unknown — ask` for a section the repo does not
answer, and ask the user about each one before you write the file.

Keep each section to what a plan copies from: commands, names, and gotchas. A section
the repo has no use for (no email, no flags) is deleted, not left empty.

````markdown
# Test plan reference

## Stack

<The command that starts the local stack, and the one that restarts services after an
env change. What the reader can assume is already running.>

## Apps and sign-in

| App | Port var | Signed in as a seeded role |
| --- | --- | --- |
| <app> | `<PORT_VAR>` | `<sign-in command> <app> <role>` |

<How a wizard opens a signed-in browser. Shell aliases do not reach a wizard, so name
the command it calls directly.>

## Accounts

<Seeded accounts, their roles and shared password, and the seeded data each one owns.
How a plan adds a user of its own.>

## Database

<The command for one SQL statement, for a SQL file, and for an interactive session.>

## Seeding

<Where the dev seed lives, and how a plan runs its own `seed.sql` and `teardown.sql`.>

## Env

<Where env values live, and what it takes for a running service to see a change.>

## Email

<How to make the app write emails somewhere a person can open them.>

## Flags

<How to turn a feature flag on for one browser or one user.>

## Programs

<The programs a wizard's `allow` line usually lists.>
````
