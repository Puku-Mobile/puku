# Puku

A private, family-only pet care app for Puffy (dog) and Haku (cat). Track daily chores, see whether each pet is at home or outside, and share photos on a family photo wall.

## Tech stack

- Next.js (App Router) + TypeScript
- Tailwind CSS
- Supabase: Postgres, Auth, Storage, Realtime, pg_cron
- Zod for request validation
- Vercel for hosting
- Installable as a PWA

## Getting started

### Prerequisites

- Node.js 24 (see `.nvmrc`) and npm
- Docker Desktop (running), for the local Supabase stack
- Supabase CLI: `brew install supabase/tap/supabase`

### Run locally

```bash
npm install
npm run db:start
cp .env.example .env.local
npm run dev
```

`npm run db:start` runs a local Supabase stack in Docker and applies the migrations in `supabase/migrations/`. Run `supabase status` to see the local URL and keys, fill them into `.env.local` (see below), then open [http://localhost:3000](http://localhost:3000).

Schema changes always go through migration files, tested locally first. Never change the hosted database by hand.

### Environment variables

| Variable                               | Where it comes from                                      |
| -------------------------------------- | -------------------------------------------------------- |
| `NEXT_PUBLIC_SUPABASE_URL`             | `supabase status` locally, or the Supabase dashboard     |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Publishable key (`sb_publishable_…`)                     |
| `SUPABASE_SECRET_KEY`                  | Secret key (`sb_secret_…`). Server only, never commit it |
| `APP_TIMEZONE`                         | The family time zone, e.g. `America/Los_Angeles`         |

`.env.local` is ignored by git. Only `.env.example`, with empty values, is committed.

## Scripts

| Command                    | What it does                                                  |
| -------------------------- | ------------------------------------------------------------- |
| `npm run dev`              | Start the dev server                                          |
| `npm run build`            | Production build                                              |
| `npm start`                | Run the production build                                      |
| `npm run lint`             | Lint the code                                                 |
| `npm run format`           | Format every file with Prettier                               |
| `npm run format:check`     | Check formatting without changing files                       |
| `npm run typecheck`        | Generate Next.js route types and run the TypeScript compiler  |
| `npm test`                 | Run all Vitest tests                                          |
| `npm run test:unit`        | Unit tests (`tests/unit/**/*Test.ts`)                         |
| `npm run test:integration` | Integration tests against local Supabase                      |
| `npm run test:db`          | pgTAP database tests (`supabase/tests/*Test.sql`)             |
| `npm run db:start`         | Start local Supabase                                          |
| `npm run db:stop`          | Stop local Supabase                                           |
| `npm run db:reset`         | Rebuild the local database from the migrations                |
| `npm run db:types`         | Regenerate `types/database.ts` from the local database schema |

## Testing

- **Unit tests** need nothing running.
- **Integration and database tests** need local Supabase running (`npm run db:start`). They never run against the hosted database.

## Continuous integration

`.github/workflows/ci.yml` runs on every pull request into `main` and every push to `main`:

1. **Checks:** lint, format check, type check, unit tests and build
2. **Database:** starts a throwaway local Supabase, then runs the pgTAP and integration tests

CI uses no real keys: the build gets placeholder values, and the database job uses the keys of its own temporary Supabase.

## Code review

Changes are reviewed locally with the `/review` skill (`.claude/skills/review/`) before they're pushed to a pull request. It checks for bugs, failure handling, security and the rules in `AGENTS.md`, and fixes real bugs test-first. Pass `--no-fix` to get a report only.

## Project conventions

Coding rules (naming, folder layout, error handling, logging, secrets) are in [`AGENTS.md`](AGENTS.md).
