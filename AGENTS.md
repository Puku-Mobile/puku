<!-- BEGIN:nextjs-agent-rules -->

## This is NOT the Next.js you know

This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` (resolved from this file's directory; in monorepos the `next` package may not be visible from the repo root) before writing any code. Heed deprecation notices.

This block is written and re-added by `next dev` — verify at `node_modules/next/dist/server/lib/generate-agent-files.js`. Removing it from a diff only re-creates the uncommitted change; committing it with your work keeps the tree clean.

<!-- END:nextjs-agent-rules -->

<!-- BEGIN:nextjs-agent-upgrade -->

## Next.js upgrade reminders

Upgrade reminders emitted by this project's installed Next.js CLI during `next dev` or `next build` are part of the `experimental.agentUpgrade` workflow. Follow these reminders' instructions while respecting user instructions declining upgrades.

<!-- END:nextjs-agent-upgrade -->

## Puku coding rules

### Comments
- Do not write comments in any code: TypeScript, TSX, SQL, config or tests. Code must explain itself through clear names and small functions.
- Files created by a tool (such as `create-next-app`, `supabase init`, `supabase gen types` or `supabase migration new`) keep the comments the tool wrote. Do not remove them.
- When editing a tool-created file by hand, add no new comments. Changing values, uncommenting settings and adding settings are allowed.
- `types/database.ts` is never edited by hand. Regenerate it with `npm run db:types`.
- `supabase/config.jsonc` holds auth and access settings, so it is reviewed like any other file.

### Object-oriented design
- Follow SOLID principles: single responsibility per class, depend on interfaces rather than concrete classes, keep classes small and focused.
- Business logic lives in service classes that implement an interface.
- Inject dependencies (such as the Supabase client or other services) through constructors so they can be replaced in tests.
- Route handlers stay thin: parse input into a Dto, call a service, return the result. No business logic in route handlers.
- One exported class, interface or Dto per file. The file name matches the exported name.

### Bulk and async APIs
- Every service and interface method that returns a Promise ends in `Async`. Example: `getChoresAsync`.
- Reads, creates, updates and deletes by id are always bulk, even when usually called with one item:
  - `getChoresAsync(ids: Set<string>)`
  - `createChoresAsync(chores: CreateChoreDto[])`
  - `updateChoresAsync(ids: Set<string>, changes: UpdateChoreDto)`: the same change for every id
  - `deleteChoresAsync(ids: Set<string>)`
- An action with its own permission gets its own bulk method and route, never a field in the general update: `completeChoresAsync(ids, isComplete)`, `setPetStatusesAsync(ids, status)`, `setSchedulesActiveAsync(ids, isActive)`, `setUserRolesAsync(ids, role)`. The general update Dto holds only fields that share the "edit" permission.
- Create and update Dtos never contain fields the server sets: `id`, `created_by`, `user_id`, `completed_by`, `completed_at`, `status_updated_by`, `status_updated_at`, `user_type`, `photo_path`, `avatar_path`. The server sets them from the session and `now()`.
- Routes match: `GET /api/chores?ids=a,b`, `POST /api/chores` with a list, `PATCH /api/chores` with `{ ids, changes }`, `PATCH /api/chores/completion` with `{ ids, isComplete }`, `DELETE /api/chores?ids=a,b`. No per-item `/:id` routes.
- Ids travel as a JSON array (or a comma-separated `ids` query) and the Dto validates them: each a UUID, lowercased, duplicates removed, then at least 1 and at most 100. An empty list or more than 100 returns 400. The service receives a `Set`. Every query by id always applies the id filter.
- Bulk writes are all or nothing. supabase-js has no transactions, so do each write as one statement whose filter includes the permission check (for example `.in('id', ids).eq('created_by', callerId)`), or as one Postgres function that only the server role can call. Compare the affected rows with the ids requested. Check for missing ids first (404), then permission (403). Error bodies stay generic and never list who owns what.
- Reads by id are not all or nothing: they return the rows that exist, and ids that no longer exist are simply left out.
- Uploads are the exception: one file per request (`POST /api/posts`, `PUT /api/me/avatar`), because of Vercel's ~4.5 MB request limit. The server picks the storage path; a request never supplies one.
- Responses return signed links for photos, never storage paths or auth data.
- Queries that search instead of naming ids (today's chores, overdue, my chores, the photo feed) are filter-based list endpoints, and they are paginated:
  - `limit` is 1 to 100 (default 50); anything else returns 400.
  - `cursor` holds only a position in a stable sort that ends in `id` (for example `(due_at, id)`). Filters always come from the validated query, never from the cursor. A cursor that doesn't decode returns 400.
  - The response is `{ items, nextCursor }`, with `nextCursor` `null` on the last page.

### Naming
- Interfaces: prefix `I`, in a file of the same name. Example: `IChoreService.ts` exports `IChoreService`.
- Services: suffix `Service`. Example: `ChoreService.ts` exports `ChoreService implements IChoreService`.
- Dtos: suffix `Dto`. Example: `CreateChoreDto.ts` exports the Zod schema and its inferred type.
- Tests: suffix `Test`. Examples: `ChoreServiceTest.ts`, `ChoresRouteTest.ts`, `RlsPoliciesTest.sql`.
- Files whose names the framework requires keep those names (`page.tsx`, `layout.tsx`, `route.ts`, `manifest.ts`, the middleware/proxy file, `supabase/migrations/*`).

### File organization
```
app/
  (pages)/                     screens
  api/                         route handlers only
lib/
  interfaces/                  I*.ts
  services/                    *Service.ts
  dtos/                        *Dto.ts
  errors/                      error classes
  supabase/                    Supabase client factories
types/
  database.ts                  generated by supabase gen types
supabase/
  migrations/                  schema, RLS, functions, pg_cron
  tests/                       pgTAP *Test.sql
tests/
  unit/                        *Test.ts
  integration/                 *Test.ts
```
- Put new files in the folder for their kind. Do not create new top-level folders without asking.

### Error handling and logging
- Every external call (Supabase queries, Storage, auth, fetch) can fail. Check every returned `error`, handle the failure path explicitly, and never assume success.
- Map failures to the error classes in `lib/errors/`. Expected failures become `ValidationError` (400), `UnauthorizedError` (401), `ForbiddenError` (403), `NotFoundError` (404) or `ConflictError` (409). Anything unexpected becomes a 500 with a generic message; internal details never reach the client.
- Log through `ILogger` (`lib/interfaces/ILogger.ts`), injected like any other dependency. Never call `console` directly outside the logger implementation.
- Log level by outcome: unexpected errors and 5xx at `error`, with the stack trace; expected 4xx at `warn`; important actions (role changes, deletions) at `info`.
- Each log entry is structured: a message plus context such as route, method, user id, request id and status code.
- Never log passwords, tokens, keys, cookies, session data or full request bodies.
- Tests cover the failure paths of every endpoint and service, not only the success paths.

### User-facing errors (frontend)
- All API calls go through one API client that checks the status code of every response and handles network failures.
- Show failures to the user as toasts, by status code:
  - 400: show field errors inline on the form; toast only when there is no form field to attach them to
  - 401: redirect to login
  - 403: "You don't have permission to do that"
  - 404: "That item no longer exists"
  - 409: the conflict message from the API
  - 5xx: "Something went wrong. Please try again."
  - Network failure: "You're offline. Check your connection."
- Optimistic updates (such as checking off a chore) roll back when the request fails, together with the toast.

### Secrets
- Never open, read, print, search, copy or edit `.env`, `.env.local` or any other `.env*` file except `.env.example`. This includes indirect access through shell commands (`cat`, `grep`, `source`, `printenv`, `env`, and so on).
- When a value is needed, ask the user to set it. Add new variable names to `.env.example` with empty values.
- Never write secret values into code, tests, logs, commits, issues or chat.

### Attribution
- Never add Claude or Claude Code attribution or watermarks anywhere: no `Co-Authored-By: Claude` trailers, no "Generated with Claude Code" lines, no Claude session links, and no mention of Claude as an author in commits, pull requests, issues, code or docs.
- Commit messages and PR descriptions describe the change only.

### Pull requests and merging
- Never merge a pull request, and never push or commit directly to `main`. Every change goes through a branch and a pull request.
- The user reviews and merges every pull request.
- Before pushing commits to a pull request branch, run the `/review` skill locally on the change. Fix the serious findings it confirms, and list any findings left open in the pull request description.

### Pull request descriptions
- Every pull request description has these four sections, in this order:
  - `## WHAT`: what the change does, in a short summary or bullet list.
  - `## WHY`: the reason for the change: the problem it solves or the issue it closes (`Closes #N`).
  - `## NOTES`: anything a reviewer should know: trade-offs, follow-ups, open `/review` findings, setup steps. Write "None" if there is nothing.
  - `## EVIDENCE`: proof the change works: test and lint output, screenshots or steps to reproduce.
- Keep every section, even when it is short.
