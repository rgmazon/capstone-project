# Recommended Libraries & Tooling — Next.js Rewrite

Companion to [IMPROVEMENT_PLAN.md](./IMPROVEMENT_PLAN.md) (which confirms **Next.js + TypeScript + Tailwind**) and [PROJECT_DOCUMENTATION.md](./PROJECT_DOCUMENTATION.md) (feature inventory of the current app). This doc lists concrete library choices per concern, picked specifically for what this app needs: permit PDFs, ID card images, admin data tables with export, a species catalog, charts, forms, and file uploads.

**Selection rule applied throughout: MIT/Apache-2.0/BSD-licensed and free to self-host, with no seat-based or usage-based paid tier required to run this app.** Where a service has a generous free tier (e.g. email sending) but isn't strictly open-source, that's called out explicitly so it's a deliberate choice, not a hidden cost.

---

## 1. UI foundation

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Component primitives | **shadcn/ui** (built on Radix UI + Tailwind) | MIT | Not an npm dependency — you copy the component source into your repo, so there's no version lock-in or bundle bloat. Covers dialogs/modals, dropdowns, tabs, forms, tooltips, popovers as a base for everything else below. |
| Icons | **lucide-react** | ISC (MIT-equivalent) | The default icon set shadcn/ui ships examples with; consistent stroke style, tree-shakeable (only used icons ship), actively maintained fork of Feather Icons. |
| Modals / dialogs | **Radix UI Dialog** (via shadcn/ui) | MIT | Handles focus trapping, escape-to-close, and ARIA out of the box — the current app's Bootstrap modals have none of this. One implementation replaces the current permit-approval, species-edit, and violation modals alike. |
| Toasts / notifications (UI, not the DB `notifications` table) | **sonner** | MIT | Pairs natively with shadcn/ui; needed for async form feedback (approve/settle/save) once you move off full-page reloads. |
| Date picking | **react-day-picker** (via shadcn/ui `Calendar`) | MIT | Used for DOB, permit dates, violation/payment dates — accessible, themeable with Tailwind. |

---

## 2. Forms & validation

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Form state | **React Hook Form** | MIT | Uncontrolled-input performance (matters for the permit application form — 30+ fields) and first-class TypeScript support. |
| Schema validation | **Zod** | MIT | Define the schema once, use it for both client-side form validation and server-side API/route-handler validation — closes the "no CSRF/no validation" gap flagged in the improvement plan. Also shareable with a future React Native mobile client, per the earlier stack discussion. |

---

## 3. Data tables (admin lists: permits, violations, users, species)

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Table logic | **TanStack Table** | MIT | Headless — sorting/filtering/pagination logic without imposing markup, so it drops cleanly into shadcn/ui-styled tables. Direct replacement for the current jQuery DataTables usage, but server-side-pagination-ready (the improvement plan flags full-table client loads as a performance problem today). |
| Large/virtualized lists (optional, if a list grows past a few hundred rows) | **TanStack Virtual** | MIT | Same author/ecosystem as TanStack Table; only needed if pagination isn't enough for a given view. |

---

## 4. PDF & image generation (permit document, ID card)

This replaces the current three duplicated jsPDF+html2canvas implementations with one canonical approach per output type.

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Permit document PDF | **@react-pdf/renderer** | MIT | Define the permit document as React components, render to PDF **server-side** in a Next.js route handler. No client CPU cost, no cross-browser rendering drift (the current client-side jsPDF+html2canvas approach is exactly the kind of layout drift this avoids). |
| ID card image (PNG/JPEG) | **satori** + **@resvg/resvg-js** | MIT / MPL-2.0 | Satori (built by Vercel, same engine behind Next.js's `next/og`) turns JSX+CSS into SVG; resvg rasterizes that SVG to PNG server-side. Replaces html2canvas — same "define as JSX" ergonomics as the permit PDF, still server-side, still no per-browser rendering differences. |
| Table export to Excel (replacing DataTables' Buttons/JSZip export) | **SheetJS (xlsx, community/CE build)** | Apache-2.0 | Generates `.xlsx` client- or server-side without the DataTables+JSZip+Buttons bundle the current app carries. |

> Table export to PDF can reuse `@react-pdf/renderer` (define a simple tabular layout) instead of adding a second PDF library like jsPDF for that purpose.

---

## 5. Maps (BMS sightings map — planned feature)

Supports the sightings-map feature described in [IMPROVEMENT_PLAN.md §5](./IMPROVEMENT_PLAN.md#5-new-feature-bms-sightings-map): plotting species sightings geographically by user-dropped pin, filterable by date range.

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Map rendering | **react-leaflet** (Leaflet) or **MapLibre GL** | BSD-2-Clause (Leaflet) / BSD-3-Clause (MapLibre) | Both are free with no API key and no usage cap when paired with OpenStreetMap tiles. Leaflet is simpler to integrate for pin-drop + popups; MapLibre GL (a true open-source fork of pre-proprietary Mapbox GL) gives smoother vector-tile rendering if the map becomes a bigger part of the product. Mapbox GL itself is intentionally ruled out — proprietary tiles, usage-capped free tier (50k loads/mo). |
| Map tiles | **OpenStreetMap** raster tiles, or **OpenFreeMap** vector tiles | ODbL (data) / free hosting | No API key, no request cap, no billing risk — matches the "all must be free" requirement better than any commercial tile provider. |
| Marker clustering | **leaflet.markercluster** (with Leaflet) or **react-leaflet-cluster** | MIT | Prevents the map from turning into overlapping pins at high-traffic sites over multiple years — clusters are expanded to individual/grouped markers as the map zooms in. |
| Geolocation (pre-fill pin from device GPS) | Browser-native `navigator.geolocation` | Built-in, free | No library needed — used to default the drop-pin location to "here" on mobile before the user drags to adjust. |

---

## 6. Charts (admin dashboard: users-by-municipality, BMS totals-by-species)

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Charts | **Recharts** | MIT | React-native component API (no manual canvas/DOM wiring like the current server-rendered Chart.js `include`s), composes cleanly with Tailwind for theming, and is fetched/rendered client-side from an API route — closing the "no AJAX anywhere" gap the improvement plan calls out as the biggest perceived-performance win available. |

---

## 7. Database & data access

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| ORM | **Prisma** | Apache-2.0 | Parameterized queries by default (closes the SQL-injection findings), typed schema matching [schema.sql](./schema.sql) directly, migrations built in. Drizzle is a valid lighter-weight alternative if you prefer SQL-first syntax over Prisma's schema DSL — both are free; pick one and standardize (don't run both, unlike the current app's 3 duplicate DB-connection classes). |
| Database | **MySQL 8** or **MariaDB 10.5+** | GPL / free | No engine change required — `schema.sql` targets exactly this, so the existing data/hosting doesn't need to move to a new DB engine to get all the improvements. |

---

## 8. Auth

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Auth framework | **Auth.js (NextAuth v5)** with the Credentials provider | ISC (MIT-equivalent) | Handles session cookies, CSRF protection on auth routes, and role-based callbacks across all three tiers (`User`/`Staff`/`Admin` — see [IMPROVEMENT_PLAN.md §1](./IMPROVEMENT_PLAN.md#role-model-admin--staff--user)) out of the box — replaces the current app's hand-rolled `$_SESSION['user_id']`/`$_SESSION['admin_id']` pattern with one central guard instead of every page re-implementing its own check. |
| Password hashing | **bcrypt** (via `bcryptjs` or native `crypto` scrypt) | MIT | Already specified in the improvement plan's security track — pairs with Auth.js's Credentials provider directly. |

---

## 9. Email

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Transactional email (OTP-replacement token links, permit-approval notices) | **Nodemailer** | MIT | Fully open-source, works with the same Gmail SMTP the app already uses (after rotating the leaked credentials) or any SMTP provider — no vendor/usage limits, zero migration cost for the sending side. |
| Optional upgrade path | **Resend** | Free tier (3,000 emails/mo), not OSS | Nicer React-based email templates (`react-email`, MIT) and delivery analytics, if/when SMTP deliverability becomes a pain point. Flagged as a paid-tier-adjacent service, not a default. |

---

## 10. File uploads & image handling

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Upload handling | Next.js Route Handlers + `formidable` or native `FormData` API | MIT / built-in | No need for a heavy upload library for this app's scale (profile pics, species photos, ID backgrounds). |
| Server-side file-type validation | **file-type** (magic-byte sniffing, not extension-trusting) | MIT | Directly closes the "client-extension-check only" upload vulnerability flagged in the improvement plan's security track. |
| Image optimization | **next/image** (built into Next.js) | Free, built-in | Automatic lazy-loading/resizing/format-negotiation for `uploaded_img/`-equivalent assets — addresses the "no optimization pipeline today" performance finding without adding a dependency. |
| Storage | Local disk (fine at this app's scale) or **Cloudflare R2** if moving off a single server | Free tier: 10 GB storage / 1M reads-month | Only needed if the deployment target is serverless (no persistent local disk) — not required for a traditional VPS deployment. |

---

## 11. Supporting tooling (not user-facing, but worth deciding up front)

| Concern | Recommendation | License | Why here |
|---|---|---|---|
| Data fetching / client cache | **TanStack Query** | MIT | Needed once admin/user views move off full-page reloads to fetch-based partial updates (the improvement plan's top UX finding). |
| Rate limiting (login, OTP/reset requests) | **Upstash Ratelimit** (self-hostable against any Redis, including a free local Redis) | MIT (library) | Directly closes the "no rate limiting on login/OTP" item in the improvement plan's security track. Upstash-the-hosted-service has a free tier; the library itself works against self-hosted Redis at zero cost. |
| Testing | **Vitest** + **React Testing Library** (unit), **Playwright** (e2e) | MIT | Worth deciding before the rewrite starts, not after — retrofitting tests onto the current app (which has none) is far more expensive than writing them alongside new features. |

---

## Summary: what this replaces

| Current (PHP app) | Replaced by |
|---|---|
| Bootstrap (mixed versions) + jQuery (2 versions) | Tailwind CSS + shadcn/ui + lucide-react |
| DataTables + Buttons + JSZip + pdfmake | TanStack Table + SheetJS |
| jsPDF + html2canvas + FileSaver.js (×3 duplicated implementations) | @react-pdf/renderer (permit PDF) + satori/resvg (ID card image) |
| Chart.js via server-rendered PHP `include` | Recharts, fetched client-side |
| PHPMailer (Composer dep + duplicate vendored copy) | Nodemailer (or Resend as a paid-tier upgrade) |
| Mixed PDO/mysqli, 3 duplicate connection classes | Prisma (or Drizzle) over `schema.sql` |
| Hand-rolled `$_SESSION` checks per page | Auth.js (NextAuth) with Credentials provider |
| `league/oauth2-google` (declared, unused) | Dropped — reintroduce only if real Google login is a requirement |

All picks above are free to run in production at this app's scale with no paid tier required, except where explicitly marked as an optional upgrade (Resend, hosted Upstash, hosted R2 beyond its free tier).
