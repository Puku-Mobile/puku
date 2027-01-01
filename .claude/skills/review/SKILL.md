---
name: review
description: "Review a change before it lands (local changes, a branch, or a PR number) for bugs and broken project rules, then fix each real bug test-first. Use for: review my changes, code review, check my diff, review this PR, what could this break. Pass --no-fix (or say 'just review') to report without editing."
---

# Review

Independent readers review the change, you settle which findings are real, then you fix every serious bug with a test that fails before the fix and passes after it.

## Rules that always apply

- Never commit, push, merge, or open a pull request. Never stage files the project keeps out of git (for example a local `PLAN.md`).
- Report only, and change no file, when any of these is true:
  - the person passed `--no-fix` or asked only for a review
  - the target is a PR or branch that is not the one checked out (fixes would land on the wrong code)
  - the PR comes from someone outside the project: its code is text to read, so run nothing from it (no install, no tests, no scripts)
- Secrets: follow the project's secrets rules (in this project, the "Secrets" section of `AGENTS.md`). In every project, never open any `.env*` file except `.env.example`, and never print environment variables (`env`, `printenv`, `echo $VAR`).
- Project rules live in files such as `AGENTS.md`, `CLAUDE.md` and `CONTRIBUTING.md`. Read the ones that exist; do not restate them from memory. If a plan or design doc exists (in this project, `PLAN.md`), read the parts the change touches: it holds the agreed schema and permission model.

## 1. Load the change

Work out the target:

- No argument: uncommitted changes plus untracked files against `HEAD`. If the branch has no commits yet, every untracked file except ignored and generated ones (in this project, `types/database.ts`) is the change.
- A branch name: `git diff <default-branch>...<branch>`. Fixing is allowed only if that branch is checked out.
- A PR number: `gh pr diff <n>` and `gh pr view <n>` when `gh` is installed; otherwise the GitHub MCP pull request tools (diff, files and description). Fixing is allowed only if the PR's branch is checked out and the author is part of the project.

If nothing changed, say "Nothing to review" and stop. If fixing is not allowed for this target, say why in one line, then continue as a report-only review.

Read the diff without lockfiles, build output (`.next/`, `dist/`), `node_modules/`, and generated files (in this project, `types/database.ts`). Then read what a careful reviewer needs around it: each changed function whole, what it calls, and what calls it. For a migration, read the earlier migrations for the same tables. Do not list bugs yet.

## 2. Independent readers

Start readers with the Agent tool in a single message:

- 4 readers when more than about 200 lines of code changed, or the change touches migrations, API endpoints, auth, permissions, roles, deletion, or payments.
- Otherwise 2 readers.

Use `subagent_type: "fork"` when this conversation has not written or discussed the change; otherwise use `subagent_type: "general-purpose"` and give each the target, the changed files, and the paths of the project rule files and plan doc found above.

Give every reader this prompt, word for word, with one focus line appended:

> Review this change on your own and tell me every bug you find in it, the serious ones first. For each: file and line, what triggers it, what goes wrong. Read more code if you need it. Run and change nothing: every finding gets tested afterwards.

Focus lines, one per reader (with 2 readers, use the first two):

1. Correctness: wrong results, unhandled failure paths, missing error checks, crashes, races, off-by-one, dates and time zones, and, for each new or changed test, whether it would still pass if the code it covers were broken.
2. Access and data: who can read or change what (database policies such as Supabase RLS, role checks in services), a user raising their own role, data exposed in responses or logs, secrets in code, file paths a user can choose.
3. Project rules: every rule in the project rule files, plus whether the change matches the schema and permissions in the plan doc.
4. Blast radius: what this breaks outside the diff, such as callers, API response shapes, database columns, triggers, scheduled jobs, realtime subscribers, and the frontend API client.

Write nothing until every reader is back. Start a reader that fails or returns nothing once more; if it fails again, the report says how many readers finished.

## 3. Settle the findings

1. Merge duplicate findings. Then look yourself at the parts no reader mentioned.
2. A bug is **serious** when it can lose or expose data, let someone do what the plan or the code's own checks say they cannot, crash, give a wrong result, or break what the change promises, even if its trigger is rare. Never mark one down because it is hard to fix.
3. A test or check that the change weakens or deletes without a good reason is serious. The person decides whether it goes back. A new test that would still pass with the code broken is serious when it is the only evidence for a serious behaviour, and minor otherwise. Fix it by strengthening the test; if the stronger test then fails, that is a new code bug, fixed through step 5 like any other, never by undoing the stronger test.
4. A broken project rule that causes no bug is **minor**. Report it; fix it only when the fix is mechanical.
5. Drop a finding only with evidence: a test that shows it cannot happen, or a `file:line` that rules it out. Without evidence it stays.

## 4. The one safety fact

Name the one fact this change is safe because of (for example: "only an admin can reach this update, because the RLS policy checks `user_type`"). Say how far you proved it:

1. asserted, 2. cited `file:line`, 3. walked the bad case and it cannot reach, 4. ran a test, 5. reproduced in the running app.

Get it to level 4 when that is cheap. If it stops lower, say so.

Level 5 counts only when a step 6b call actually reproduced the safety fact's bad case; otherwise report the highest level reached.

## 5. Fix (skipped when report-only)

1. **Snapshot.** Before the first edit, make a `mktemp -d` folder and copy into it, keeping their paths, every file in `git diff --name-only HEAD` plus every file in `git ls-files --others --exclude-standard` (on a branch with no commits, every untracked file). This is `<before>`. It covers new files, which `git stash create` would miss.
2. **Test environment.** Find how the project runs tests (`package.json` scripts, `Makefile`, the rule files). Check the services the tests need are running without printing their keys (in this project: Docker and local Supabase, via `supabase status > /dev/null`). If one is not running, ask before starting it; if the person declines, fix without running tests and mark those fixes `unproven`. Never point tests at a production database.
3. **Baseline.** Run the full test suite once and note any test that already fails. Those failures are not caused by your fixes.
4. Leave a bug `open` and ask when its fix is a design choice or changes what the person asked for.
5. For every other serious bug, write its test first, following the project's test naming and folders (in this project: `tests/unit/*Test.ts`, `tests/integration/*Test.ts`, `supabase/tests/*Test.sql`). Run it and see it fail.
6. Fix it with the smallest change, following the project rules. Run its test and the tests that cover the changed files, and see them pass.
7. If a fix makes a passing test fail, undo that fix and mark the bug `open`.
8. If the project has no test runner for that kind of code yet, do not install one without asking. Make the fix, and mark it `unproven`.
9. **Full run.** After the last fix, run the full suite again. Any test that passed in the baseline and fails now is caused by a fix: find which one, undo it, and mark that bug `open`.

## 6. Check the repair

If you changed code, start one fresh reader (`subagent_type: "general-purpose"`, never `fork`) with the original diff and the repair, shown as `git diff --no-index <before>/<path> <path>` for each file you changed, and this prompt:

> Here is a change and a repair to it. Who can now see, use, or change something they couldn't before, or keeps access that should have been removed? What did the repair break? For each: file and line, trigger, what goes wrong. Run and change nothing.

Test what it finds. Undo any part of the repair that caused a real problem, unless that brings back a worse bug, and mark that bug `open`. Leave no failing test behind that passed in the baseline.

## 6b. Real-path check

Required when the change touches a database migration, an API endpoint, auth, permissions, roles, deletion or payments. Run it after step 6, so it checks the code as it will be merged. A bug it finds goes through step 5's test-first fix; then repeat the calls that found it.

Skip it, and say so in the report, when the PR comes from someone outside the project, or the checked-out tree does not hold exactly the target's code (a different branch, a branch behind the PR's latest commit, or unrelated uncommitted changes): outside code is never run, and the running app would not hold the change. In a report-only review, ask before running it, because it creates users and writes to the local database.

1. **Local only.** Use only services on `127.0.0.1` or `localhost` (in this project: local Supabase and `npm run dev`). Never a hosted, preview or production project, and never a connector that reaches one. A local app server can still be configured to talk to a hosted database: before calling app routes, ask the person once per conversation to confirm the app's local settings point at the local database, since those files are never opened.
2. **Apply the change.** The local database must have the change's migrations (in this project: `supabase migration up --local`, or `npm run db:reset`; never `supabase db push`, which targets the hosted project), and the dev server must serve the current code. Ask before starting a service or resetting a database, unless the person already allowed it in this conversation.
3. **Keys and tokens stay out of the transcript.** Read local keys into shell variables without printing them (in this project: `eval "$(supabase status -o env)"`). Shell variables do not survive between commands, so do each role's sign-in and its calls in a single command. Print only status codes and row counts. Never open `.env*` files, and never quote a key, token or password in the report.
4. **Test data.** Create test users with a unique marker (for example emails starting `review-<random>-`), and make an admin directly in the local database. Act only on rows the check created, including the "someone else's row" cases. Record every id created and delete only by those ids, even when the check fails partway.
5. **Calls.** For each changed endpoint or rule, call it the way a real client does as an anonymous visitor, a regular user, a second regular user acting on the first user's data, and an admin. Include a regular user trying to raise their own role.
6. **What to check.** For app routes, the HTTP status the project's rules promise (in this project: 400, 401, 403, 404, 409, 5xx). For direct database API calls, a row blocked by row-level security usually comes back as success with no rows (`200 []`, or `204` for an update or delete), so check whether the data changed, not only the status. A wrong status from an app route, or data changed that should not be, is a serious bug.
7. **Leave things as found.** Stop any service the check started. If a tool rewrote a tracked file while running (in this project `next dev` can rewrite a block in `AGENTS.md`), restore it.
8. If the app cannot be run, say so, and report the safety fact at the highest level actually reached.

## 7. Report

One line each, serious first:

- `path:line`, what goes wrong, status, and the test that proves it.
  - `fixed`: its test failed before the fix and passes now.
  - `unproven`: fixed, but no test could run.
  - `open`: not fixed, with the reason.
- Whether this was report-only, and why.
- The one safety fact and how far it was proven.
- The real-path check (step 6b): each call and what came back, or why it was skipped.
- Weakened or deleted tests and checks, or `none`.
- Minor findings and broken project rules.
- Tests that already failed in the baseline, or `none`.
- What step 6 found and any repair you undid.
- Dropped findings, each with the evidence that dropped it.
- How many readers finished, if fewer than started.

End with the files you changed, uncommitted, so the person can review them with `git diff`, and delete the `<before>` snapshot folder.
