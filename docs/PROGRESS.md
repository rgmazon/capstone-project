# Progress Log

Tracks what's actually been built, what deviates from the other `docs/` specs, and what's still outstanding. Update this file as work continues — treat it as the source of truth for "what state is the repo in," separate from the original planning docs.

## 2026-08-06 — Fishing permit registration and renewal

Implemented the core permit workflow described in `PROJECT_DOCUMENTATION.md` §6 ("apply → approve → issue"), scoped to registration and renewal only — violations and document/ID-card generation are still out of scope.

**Shared logic** (`src/lib/permits.ts`) — `createPermitApplication`, `approvePermit`, `declinePermit`, plus read helpers (`listPermitsForUser`, `getOwnedPermit`, `listRenewablePermits`, `listPermitsForStaff`, `getPermitForStaff`). Applicant identity/municipality/barangay is snapshotted from the user's account onto the `Permit` row at apply time (matches the schema's intentional denormalization — a permit's identity data shouldn't silently change if the holder edits their account later). A user can only have one `Pending` application at a time. Server actions (`src/lib/actions/permits.ts`) wrap these for client forms, with `applyForPermit` requiring a session and `approvePermit`/`declinePermit` requiring `Staff` or `Admin` role — enforced server-side, not just hidden from nav, per `IMPROVEMENT_PLAN.md`'s "central auth middleware... per-route, not just authenticated-vs-not" guidance.

**Permit numbering fix** — the legacy app's `MAX(pnum3)+1` approach was flagged as unsafe under concurrent approvals (`PROJECT_DOCUMENTATION.md` §6, IMPROVEMENT_PLAN §2 "Now"). Replaced with a `permitSequences` row-per-(municipality, year) upsert-with-increment inside a `$transaction`, which serializes on MariaDB's row lock. Verified under real concurrency: two permits approved via `Promise.all` in the same municipality/year got sequence numbers 2 and 3, not a collision — this was the one thing worth writing a throwaway concurrency test for.

**Pages**: `(user)/permits` (list), `(user)/permits/new` (apply form, registration type New/Renewal, renewal target selector scoped to the user's own Approved/Expired permits), `(user)/permits/[id]` (detail, ownership-checked), `(staff)/staff/permits` (queue table), `(staff)/staff/permits/[id]` (detail + Approve/Decline). Added `/permits` to `src/proxy.ts`'s route-guard matcher (previously ungated — anyone could hit `/permits/new` without logging in). Added `src/components/nav-header.tsx` (sign-out + nav links) to the `(user)` and `(staff)` layouts, which were previously empty passthroughs with no way to log out from the UI.

Generated shadcn/base-ui `badge` and `table` components. Note for future base-ui component work: these primitives use a `render` prop (`<Button render={<Link href="..." />}>`), not shadcn's usual Radix `asChild` pattern.

Verified against disposable MariaDB containers (same approach as the auth-flow session below): full apply → staff-queue → approve → re-approve-rejected → renewal-eligible → renew → decline lifecycle, plus the concurrency test above, all run through the actual `src/lib/permits.ts` functions against a live database.

## 2026-08-06 — Auth UI and barangay seed data

**Auth flows** — built out the previously-stubbed pages under `(auth)/`: `login`, `register`, `forgot-password`, `reset-password/[token]`. All wired to `src/lib/auth.ts` (Credentials provider) and new server actions in `src/lib/actions/auth.ts` (`registerUser`, `requestPasswordReset`, `resetPassword`). Password reset uses the existing `PasswordResetToken` model (random token, sha256-hashed at rest, 1hr expiry, single-use) and always returns a generic success response on `forgot-password` to avoid account enumeration. Login now runs through the existing-but-previously-unused `checkLoginRateLimit` (`src/lib/ratelimit.ts`), per `IMPROVEMENT_PLAN.md`'s security track.

Generated shadcn/base-ui components (`input`, `label`, `select`, `card`, `separator`, `sonner`) via `pnpm dlx shadcn@latest add` to match the existing `button.tsx`'s "base-nova" style — no `form` component was available from the registry, so forms use `react-hook-form` + the Zod schemas in `src/lib/validations/user.ts` directly rather than a shadcn `Form` wrapper.

**Barangay seed data** — `prisma/seed.ts` now seeds all 151 barangays across the 4 municipalities (Naujan 70, Victoria 32, Socorro 26, Pola 23), sourced from PhilAtlas (PSGC-derived) since the legacy PHP app's hardcoded JS copies aren't part of this repo. `createMany` + `skipDuplicates` keeps re-runs idempotent. Violation-category seed data is still outstanding (see below).

Verified against disposable MariaDB/Redis containers (not the project's own `docker/docker-compose.yml`, whose default ports were occupied by an unrelated running project on this machine): schema load, seed run (and re-run, confirming idempotency), register page rendering real municipality/barangay data, and the full register → pending-status-blocks-login → password-verify → duplicate-rejected → reset-token-issued-and-consumed logic path against a live database. Couldn't run a full browser E2E — headless Chromium is missing system shared libraries in this environment and sudo isn't available to install them.

## 2026-08-01 — Boilerplate scaffolded

Followed `BOILERPLATE_SETUP.md` to stand up the Next.js/TypeScript/Tailwind/Prisma/Docker app at the repo root.

**App**
- Next.js 16 (App Router, Turbopack, `src/` dir, `output: "standalone"`).
- Route groups matching the three-tier role model: `(public)`, `(auth)`, `(user)`, `(staff)`, `(admin)` — stub pages created for every route in `PROJECT_DOCUMENTATION.md`.
- API route handlers stubbed under `src/app/api/` (permits, sightings, species, violations, uploads).
- Role-based route protection in `src/proxy.ts` (guards `/admin`, `/staff`, `/dashboard`, `/account`).

**Dependencies installed** (per `TECH_STACK_LIBRARIES.md`): React Hook Form + Zod, Prisma, Auth.js v5 + bcryptjs, shadcn/ui, TanStack Table/Query, @react-pdf/renderer + satori + resvg, Recharts, react-leaflet, Nodemailer, ioredis, Vitest/Playwright.

**Database**
- `docs/schema.sql` hand-translated into `prisma/schema.prisma` (14 models, 11 enums, all FKs/indexes preserved with `@map`/`@@map`).
- Docker Compose brings up MariaDB 10.11 + Redis; `docs/schema.sql` is mounted into `docker-entrypoint-initdb.d` so the container seeds its own schema on first boot.

**Verified working**: `pnpm build`, `pnpm lint`, `tsc --noEmit`, `pnpm dev` (role-gated redirects confirmed), and a full `docker compose up` → migrate-baseline → seed → dev-server round trip against a live database.

## Deviations from the docs (and why)

| Area | Doc says | Actually did | Why |
|---|---|---|---|
| Prisma config | `datasource url` in `schema.prisma` | `prisma.config.ts` + driver adapter (`@prisma/adapter-mariadb`) | Prisma has moved to v7 since the docs were written — bare `DATABASE_URL` in the schema is no longer sufficient; v7 requires an explicit SQL driver adapter instantiated in app code. |
| Prisma client import | `import { PrismaClient } from "@/generated/prisma"` | `import { PrismaClient } from "@/generated/prisma/client"` | Prisma 7's generated output has no barrel `index.ts` — only `client.ts`, `enums.ts`, `models.ts`, etc. |
| Route middleware | `src/middleware.ts` | `src/proxy.ts` | Next.js 16 deprecated the `middleware` file convention in favor of `proxy` (also now defaults to the Node.js runtime instead of Edge). Per `AGENTS.md`'s instruction to check `node_modules/next/dist/docs/` for breaking changes before writing code. |
| Rate limiting | "Upstash Ratelimit" | Hand-rolled INCR+EXPIRE limiter on plain `ioredis` (`src/lib/ratelimit.ts`) | `@upstash/ratelimit` needs a REST-compatible Redis endpoint; the project's actual Docker setup runs plain `redis:7-alpine` with no REST proxy. A custom limiter matches the real infra without adding an unnecessary service. |
| `docker-compose.prod.yml` | Sample has a duplicate `restart: unless-stopped` under `db:` | Removed the duplicate | Copy-paste bug in the doc's sample YAML. |
| `docs/schema.sql` | `violations` table has `CONSTRAINT chk_violations_respondent CHECK (permit_id IS NOT NULL OR respondent_name IS NOT NULL)` | Constraint removed (see inline comment in `schema.sql`) | MariaDB (error 1901) rejects a `CHECK` constraint referencing a column that also carries an `ON DELETE SET NULL` foreign key action. This silently aborted the DB init script partway through, leaving 7 of 14 tables uncreated. Rule should be enforced at the application layer instead. |
| `.env` / `docker-compose.yml` | `DATABASE_URL` on port 3306 | Container DB mapped to host port **3307** (`DATABASE_URL` updated to match) | Port 3306 is already bound by a native MySQL/MariaDB service on the Windows host (WSL2 shares host ports via localhost forwarding). |
| Running `docker compose` from repo root with `-f docker/docker-compose.yml` | — | Must pass `--env-file .env` explicitly | Docker Compose resolves the default `.env` relative to the compose file's directory (`docker/`), not the CLI's working directory, so root-level `.env` values (`DB_USER`, `DB_PASSWORD`, etc.) were silently blank without the flag. |
| `dotenv` package | Not listed in `TECH_STACK_LIBRARIES.md` | Added as a devDependency | `prisma.config.ts` does `import "dotenv/config"` to load `.env` for CLI commands (`migrate`, `db seed`) — required, not optional, once you move to the Prisma 7 config file pattern. |

## Current state of the database

- Schema applied via the Docker init script (`docs/schema.sql`, fixed version) — all 14 tables exist.
- Prisma migration history baselined: a single `0_init` migration was generated via `prisma migrate diff` and marked applied with `prisma migrate resolve --applied`, since the schema was already live before Prisma Migrate entered the picture. Future schema changes should go through normal `prisma migrate dev`.
- Seed script (`prisma/seed.ts`) has run successfully and inserted the 4 municipalities (Naujan, Victoria, Socorro, Pola) and their 151 barangays.

## Outstanding / TODO

- **Violation-category seed data** — not present in `docs/schema.sql` or anywhere in this repo. Needs to be pulled from the legacy PHP app (see `PROJECT_DOCUMENTATION.md` §8) before violations features are usable end-to-end.
- **Real feature implementation** — all pages under `(public)/(admin)` and all API routes (`species`, `sightings`, `uploads`, `violations`) are still stubs. `(auth)` and permit registration/renewal under `(user)`/`(staff)` are now implemented — see above.
- **Admin user-activation UI** — new users are created with `Pending` status by design (role model in `IMPROVEMENT_PLAN.md`), but there's no admin screen yet to activate/reject them, so no one can actually log in post-registration until `(admin)/users` is built. This now also blocks testing the permit flow end-to-end as a real new signup, since the applicant account needs to be `Active` first.
- **Permit document/ID card generation** — approving a permit now assigns a real `permitNum` and sets validity dates, but there's no PDF or wallet ID card output yet (`IMPROVEMENT_PLAN.md` §3 "Next" — consolidate the legacy app's three duplicate implementations into one, don't port them as-is).
- **`(admin)/permits`** — staff can approve/decline; there's no admin-side permits view yet (admins should have at least the same visibility, per the role model).
- **No production Docker run yet** — `docker/docker-compose.prod.yml` has not been exercised end-to-end.
