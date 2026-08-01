# Boilerplate Setup — Project Scaffolding, Folder Structure & Docker

Companion to [IMPROVEMENT_PLAN.md](./IMPROVEMENT_PLAN.md) (stack decision: Next.js) and [TECH_STACK_LIBRARIES.md](./TECH_STACK_LIBRARIES.md) (library choices referenced below). This doc covers **how to actually initialize the new repo**: the create command, the folder/file layout, and a Docker setup for local dev + production.

---

## 1. Project initialization

```bash
pnpm create next-app nlnp-pamo-opmds \
  --typescript \
  --tailwind \
  --app \
  --src-dir \
  --import-alias "@/*" \
  --eslint \
  --use-pnpm
```

This gives App Router, TypeScript, Tailwind, and a `src/` directory (kept separate from config files at the repo root) out of the box — no separate Vite setup, matching the decision in [IMPROVEMENT_PLAN.md §3](./IMPROVEMENT_PLAN.md).

Immediately after scaffolding, add the core dependencies decided in TECH_STACK_LIBRARIES.md:

```bash
# Forms & validation
pnpm add react-hook-form zod @hookform/resolvers

# Data access
pnpm add prisma @prisma/client
pnpm dlx prisma init

# Auth
pnpm add next-auth@beta bcryptjs
pnpm add -D @types/bcryptjs

# UI foundation
pnpm dlx shadcn@latest init
pnpm add lucide-react sonner react-day-picker

# Tables
pnpm add @tanstack/react-table

# PDF / ID card generation
pnpm add @react-pdf/renderer satori @resvg/resvg-js

# Charts
pnpm add recharts

# Maps
pnpm add react-leaflet leaflet react-leaflet-cluster
pnpm add -D @types/leaflet

# Email
pnpm add nodemailer
pnpm add -D @types/nodemailer

# Data fetching
pnpm add @tanstack/react-query

# File-type validation
pnpm add file-type

# Testing
pnpm add -D vitest @testing-library/react @testing-library/jest-dom jsdom
pnpm add -D @playwright/test
```

---

## 2. Folder & file structure

```
nlnp-pamo-opmds/
├── docker/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── docker-compose.prod.yml
├── prisma/
│   ├── schema.prisma
│   ├── migrations/
│   └── seed.ts
├── public/
│   └── images/
├── src/
│   ├── app/
│   │   ├── (public)/                  # SSG/ISR-friendly public pages
│   │   │   ├── page.tsx               # landing page
│   │   │   ├── species/
│   │   │   │   ├── page.tsx           # species catalog
│   │   │   │   └── [id]/page.tsx
│   │   │   ├── contact/page.tsx
│   │   │   └── layout.tsx
│   │   ├── (auth)/
│   │   │   ├── login/page.tsx
│   │   │   ├── register/page.tsx
│   │   │   ├── forgot-password/page.tsx
│   │   │   └── reset-password/[token]/page.tsx
│   │   ├── (user)/                    # role: User
│   │   │   ├── dashboard/page.tsx
│   │   │   ├── permits/
│   │   │   │   ├── page.tsx
│   │   │   │   ├── new/page.tsx
│   │   │   │   └── [id]/page.tsx
│   │   │   ├── bms/
│   │   │   │   ├── page.tsx           # submit sighting
│   │   │   │   └── map/page.tsx       # sightings map
│   │   │   ├── notifications/page.tsx
│   │   │   └── account/page.tsx
│   │   ├── (staff)/                   # role: Staff
│   │   │   └── staff/
│   │   │       └── permits/
│   │   │           ├── page.tsx
│   │   │           └── [id]/page.tsx
│   │   ├── (admin)/                   # role: Admin
│   │   │   └── admin/
│   │   │       ├── dashboard/page.tsx
│   │   │       ├── users/page.tsx
│   │   │       ├── permits/page.tsx
│   │   │       ├── violations/page.tsx
│   │   │       ├── species/page.tsx
│   │   │       ├── bms/
│   │   │       │   ├── page.tsx       # BMS results/reporting
│   │   │       │   └── map/page.tsx
│   │   │       └── messages/page.tsx
│   │   ├── api/
│   │   │   ├── auth/[...nextauth]/route.ts
│   │   │   ├── permits/route.ts
│   │   │   ├── permits/[id]/route.ts
│   │   │   ├── sightings/route.ts
│   │   │   ├── sightings/summary/route.ts   # time-series aggregation endpoint
│   │   │   ├── species/route.ts
│   │   │   ├── violations/route.ts
│   │   │   └── uploads/route.ts
│   │   ├── layout.tsx
│   │   └── globals.css
│   ├── components/
│   │   ├── ui/                        # shadcn/ui generated components
│   │   ├── forms/
│   │   ├── tables/
│   │   ├── map/
│   │   │   ├── sightings-map.tsx
│   │   │   └── pin-picker.tsx
│   │   ├── charts/
│   │   └── pdf/
│   │       ├── permit-document.tsx    # @react-pdf/renderer component
│   │       └── id-card.tsx            # satori component
│   ├── lib/
│   │   ├── auth.ts                    # Auth.js config + role callbacks
│   │   ├── prisma.ts                  # Prisma client singleton
│   │   ├── mailer.ts                  # Nodemailer config
│   │   ├── ratelimit.ts               # Upstash Ratelimit config
│   │   └── validations/               # Zod schemas (shared client+server)
│   │       ├── permit.ts
│   │       ├── sighting.ts
│   │       └── user.ts
│   ├── hooks/
│   ├── types/
│   └── middleware.ts                  # role-based route protection
├── tests/
│   ├── unit/
│   └── e2e/
├── .env.example
├── .env                                # gitignored
├── .dockerignore
├── .gitignore
├── next.config.ts
├── tsconfig.json
├── package.json
└── README.md
```

Notes:
- Route groups `(public)`, `(auth)`, `(user)`, `(staff)`, `(admin)` map directly to the three-tier role model from [IMPROVEMENT_PLAN.md §1](./IMPROVEMENT_PLAN.md) — `middleware.ts` is where role checks are enforced centrally, replacing the current app's per-page `$_SESSION` checks.
- `lib/validations/` holds Zod schemas usable by both client-side forms (React Hook Form) and server-side route handlers — the same schemas are portable to a future React Native app, per the original stack discussion.
- `prisma/schema.prisma` is generated from [schema.sql](./schema.sql) (via `prisma db pull` against a DB already running that schema, or hand-translated table-by-table).

---

## 3. Dockerization

Two concerns: a **dev** compose file (hot reload, bind-mounted source) and a **prod** compose file (multi-stage build, no source mount). Both share one `Dockerfile` using build stages.

### `docker/Dockerfile`

```dockerfile
# ---- base ----
FROM node:20-alpine AS base
WORKDIR /app
RUN corepack enable && corepack prepare pnpm@latest --activate
COPY package.json pnpm-lock.yaml ./

# ---- dependencies ----
FROM base AS deps
RUN pnpm install --frozen-lockfile

# ---- dev ----
FROM base AS dev
RUN pnpm install --frozen-lockfile
COPY . .
EXPOSE 3000
CMD ["pnpm", "dev"]

# ---- build ----
FROM deps AS build
COPY . .
RUN pnpm dlx prisma generate
RUN pnpm build

# ---- production ----
FROM node:20-alpine AS production
WORKDIR /app
ENV NODE_ENV=production
COPY --from=build /app/public ./public
COPY --from=build /app/.next/standalone ./
COPY --from=build /app/.next/static ./.next/static
COPY --from=build /app/prisma ./prisma
EXPOSE 3000
CMD ["node", "server.js"]
```

> Requires `output: 'standalone'` in `next.config.ts` so the production image only needs the traced dependency subset, not the full `node_modules`.

### `next.config.ts` addition

```ts
const nextConfig = {
  output: 'standalone',
};
export default nextConfig;
```

### `docker/docker-compose.yml` (local dev)

```yaml
services:
  app:
    build:
      context: ..
      dockerfile: docker/Dockerfile
      target: dev
    ports:
      - "3000:3000"
    volumes:
      - ../:/app
      - /app/node_modules
      - /app/.next
    env_file:
      - ../.env
    depends_on:
      db:
        condition: service_healthy

  db:
    image: mariadb:10.11
    restart: unless-stopped
    environment:
      MARIADB_ROOT_PASSWORD: ${DB_ROOT_PASSWORD}
      MARIADB_DATABASE: ${DB_NAME}
      MARIADB_USER: ${DB_USER}
      MARIADB_PASSWORD: ${DB_PASSWORD}
    ports:
      - "3306:3306"
    volumes:
      - db_data:/var/lib/mysql
      - ../docs/schema.sql:/docker-entrypoint-initdb.d/01-schema.sql:ro
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
      interval: 5s
      timeout: 5s
      retries: 10

  redis:
    image: redis:7-alpine
    restart: unless-stopped
    ports:
      - "6379:6379"

volumes:
  db_data:
```

Mounting `docs/schema.sql` into MariaDB's `docker-entrypoint-initdb.d/` means a fresh `docker compose up` seeds the schema automatically — no manual import step.

### `docker/docker-compose.prod.yml`

```yaml
services:
  app:
    build:
      context: ..
      dockerfile: docker/Dockerfile
      target: production
    restart: unless-stopped
    ports:
      - "3000:3000"
    env_file:
      - ../.env
    depends_on:
      - db
      - redis

  db:
    image: mariadb:10.11
    restart: unless-stopped
    environment:
      MARIADB_ROOT_PASSWORD: ${DB_ROOT_PASSWORD}
      MARIADB_DATABASE: ${DB_NAME}
      MARIADB_USER: ${DB_USER}
      MARIADB_PASSWORD: ${DB_PASSWORD}
    volumes:
      - db_data:/var/lib/mysql
    restart: unless-stopped

  redis:
    image: redis:7-alpine
    restart: unless-stopped

volumes:
  db_data:
```

No bind mount of source in prod — the image is self-contained from the `production` build stage. `redis` backs Upstash Ratelimit's self-hosted mode (see [TECH_STACK_LIBRARIES.md §11](./TECH_STACK_LIBRARIES.md)).

### `.dockerignore`

```
node_modules
.next
.git
.env
.env.local
npm-debug.log
docs
tests
*.md
```

### Usage

```bash
# Dev (hot reload)
docker compose -f docker/docker-compose.yml up

# Prod
docker compose -f docker/docker-compose.prod.yml up -d --build
```

---

## 4. Environment variables (`.env.example`)

```
# Database
DATABASE_URL="mysql://user:password@db:3306/nlnp_pamo"
DB_ROOT_PASSWORD=
DB_NAME=nlnp_pamo
DB_USER=
DB_PASSWORD=

# Auth.js
AUTH_SECRET=
AUTH_URL=http://localhost:3000

# Email (Nodemailer/SMTP)
SMTP_HOST=
SMTP_PORT=587
SMTP_USER=
SMTP_PASSWORD=
MAIL_FROM="NLNP-PAMO <no-reply@example.com>"

# Rate limiting
REDIS_URL="redis://redis:6379"
```

This replaces the current app's hardcoded/leaked Gmail SMTP credentials (flagged in [IMPROVEMENT_PLAN.md §1](./IMPROVEMENT_PLAN.md)) with env-based config from day one — `.env` is gitignored, only `.env.example` is committed.

---

## 5. First-run checklist

1. `cp .env.example .env` and fill in real values.
2. `docker compose -f docker/docker-compose.yml up -d db redis` — bring up DB/cache only first.
3. `pnpm dlx prisma migrate dev` (or `prisma db push` if starting from `schema.sql` directly) to sync Prisma with the schema.
4. `pnpm dlx prisma db seed` for reference data (municipalities, barangays, violation categories — see `docs/schema.sql`'s seed inserts).
5. `docker compose -f docker/docker-compose.yml up app` (or `pnpm dev` outside Docker for faster local iteration).
