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

- Node.js and npm
- Docker Desktop (running), for the local Supabase stack
- Supabase CLI: `brew install supabase/tap/supabase`

### Run locally

```bash
npm install
cp .env.example .env.local
npm run dev
```

Fill in `.env.local` with your local values (see below), then open [http://localhost:3000](http://localhost:3000).

### Environment variables

| Variable | Where it comes from |
|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | `supabase status` locally, or the Supabase dashboard |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Publishable key (`sb_publishable_…`) |
| `SUPABASE_SECRET_KEY` | Secret key (`sb_secret_…`). Server only, never commit it |
| `APP_TIMEZONE` | The family time zone, e.g. `America/Los_Angeles` |

`.env.local` is ignored by git. Only `.env.example`, with empty values, is committed.

## Scripts

| Command | What it does |
|---|---|
| `npm run dev` | Start the dev server |
| `npm run build` | Production build |
| `npm start` | Run the production build |
| `npm run lint` | Lint the code |

## Automated code review

Every non-draft pull request is reviewed by Claude through the Claude Code GitHub Action (`.github/workflows/claude-review.yml`). It checks for bugs, failure handling, security and the rules in `AGENTS.md`, then comments on the PR. It never changes code.

- Auth: the `CLAUDE_CODE_OAUTH_TOKEN` repository secret, created with `claude setup-token`
- Cost: each review uses Claude subscription usage. Each push to an open PR starts a new review and cancels any review still running for that PR, so pushing many small commits in a row uses more. Keep a PR as a draft while it's in progress to skip reviews.

## Project conventions

Coding rules (naming, folder layout, error handling, logging, secrets) are in [`AGENTS.md`](AGENTS.md).
