# NLNP-PAMO OPMDS — Improvement Plan

Companion to [PROJECT_DOCUMENTATION.md](./PROJECT_DOCUMENTATION.md) (full technical reference of the existing app). That document describes *what exists*; this one describes *what to change, in what order, and why*. Written 2026-08-01.

This plan is scoped in four tracks — **Security**, **Data flow/process**, **Tech stack**, **Experience & performance** — each broken into **Now / Next / Later**, so it can be executed incrementally on the current PHP app even before (or instead of) a full Next.js rewrite.

---

## 0. Priority order across tracks

If only one track can be funded, do them in this order — each is a prerequisite risk for the next:

1. **Security** — active credential leak + auth weaknesses are exploitable today, regardless of what stack the app runs on.
2. **Data flow/process** — broken/duplicated workflows produce wrong data (bad permit numbers, wrong triggers), which no amount of UI polish fixes.
3. **Tech stack** — consolidating duplicated code and picking one stack reduces the surface area the other two tracks have to fix.
4. **Experience & performance** — most valuable once the underlying data and code are trustworthy.

---

## 1. Security

### Role model: Admin / Staff / User

Decided 2026-08-01 — the current app has only two roles (`User`/`Admin`); the rewrite adds a third, **Staff**, sitting between them:

| Role | Scope |
|---|---|
| **Admin** | Full control — everything Staff can do, plus user account management (activate/deactivate/edit any account, including Staff accounts), species catalog CRUD, violation categories, violations (member + non-member), messages/replies, and all reporting/dashboards. |
| **Staff** | Permit workflow only, as specified: **view** permit applications, **approve** or **decline** new permit registrations and renewals. No access to user management, species catalog, violations, or messages unless later expanded. |
| **User** | The public/fisherfolk account type — apply for a new permit or renewal, view their own permit/violation/payment history, submit BMS sightings, receive their own notifications. |

This replaces the current app's binary `role` check (`admin_id` vs. `user_id` session flags) with a real three-way check. Central auth middleware (see "Later" below) must enforce this per-route, not just "logged in vs. not" — e.g. a Staff account hitting a species-catalog-edit route should be rejected the same way an unauthenticated request would be, not merely hidden from Staff's own nav menu.

### Now (do immediately, independent of any rewrite timeline)
- [ ] **Rotate the leaked Gmail app password and Google OAuth2 token/secret** committed in root `codes.php`. Treat as already compromised — rotate in the provider console, not just delete the file.
- [ ] Delete `codes.php`, `script.php`, `cards.php`, `cards_ret.php` from the working tree and purge them from git history (`git filter-repo` or BFG), since rotation alone doesn't un-leak a already-public repo history.
- [ ] Add a `.gitignore`/pre-commit secret scan (gitleaks or truffleHog) so credentials can't be re-committed.
- [ ] Fix the SQL-injection point in `admin_modal/violation2_updatefunc.php` (raw string interpolation) and the session-derived `$user_id` interpolation in `user_pages/pdb.php` — switch to bound parameters (PDO prepared statements) as a standalone patch, not blocked on the rewrite.
- [ ] Enforce `user_status` (Pending/Active/Inactive) at login — one-line fix in `public/login.php`, currently Pending accounts can sign in.

### Next
- [ ] Replace unsalted MD5 password hashing with `password_hash()`/`password_verify()` (bcrypt/argon2 built into PHP). Migrate existing accounts with a forced reset-on-next-login rather than a live rehash of unrecoverable MD5 hashes.
- [ ] Replace the deterministic OTP (`substr(hexdec(hash('adler32', $email.'hehehe')), 0, 6)`) with a random, single-use, time-limited token (store hash + expiry in DB), and scope verification to the requesting email/account — currently any valid OTP validates any reset form.
- [ ] Server-side MIME/file-type validation for all uploads (profile pictures, species photos, ID card backgrounds) — currently client-extension-check only, which is trivially bypassed.
- [ ] Add CSRF tokens to all state-changing POST forms (approve, settle violation, edit user, etc.) — none exist today.

### Later
- [ ] Central auth middleware/guard instead of every page re-implementing its own `$_SESSION` check — must enforce the Admin/Staff/User role model above per-route, not just authenticated-vs-not.
- [ ] Rate-limit login and OTP-request endpoints to blunt credential-stuffing/brute-force.
- [ ] Move DB credentials (`inc/config.php`, `inc/conf.php` — currently root/no password, hardcoded) to environment variables, and require a real MySQL user with least-privilege grants instead of `root`.

---

## 2. Data flow / process

> A normalized replacement schema implementing the "Later" items below (real FKs, unified violations/notifications tables, decimal money columns, `permit_sequences` for safe numbering, `password_reset_tokens` replacing the OTP column) is already written out at [schema.sql](./schema.sql). Treat it as the target shape for the rewrite's database — the fixes below apply to the *current* live schema in the meantime.

### Now
- [ ] Fix the Socorro permit-approval branch that queries the legacy non-existent `permit` table instead of `permit2` — Socorro permit numbering is currently silently broken.
- [ ] Fix the trailing-comma SQL syntax bug in the non-member violation settlement handler (`violation2_updatefunc.php`).
- [ ] Add row-level locking (or a `SELECT ... FOR UPDATE` / atomic sequence table) around `permit_num` generation (`MAX(pnum3)+1`) — currently unsafe under concurrent approvals and can issue duplicate permit numbers.

### Next
- [ ] Narrow the over-broad DB triggers (`activeUser`, `approvePermit`) so they fire only on the actual status-changing update, not on *any* row update — currently every unrelated edit re-fires "Activated User" / "Permit Approved" notifications.
- [ ] Fix the payment-history join bug in `user_pages/pdb.php` (`permit2.permit_id = payment.v_id` conflates two unrelated ID columns) — verify against the actual payment→violation→permit chain before trusting any user-facing payment history.
- [ ] Fix the admin "BMS Results" view that queries a nonexistent `survey` table (currently broken/dead in production).
- [ ] Consolidate the three duplicate permit PDF/ID-card implementations (`admin_modal/`, `modal/`, `sample/`) into one canonical flow, and the three duplicate contact-reply flows (`admin_modal/read_message.php`, `reply_func.php`, `admin2/`) into one.
- [ ] Add real foreign key constraints across `permit2.user_id`, `violations.permit_id`, `bms.sp_id`, `reply.mess_id`, etc. — currently zero FKs exist; referential integrity is entirely app-enforced and silently violable.
- [ ] Fix `violations2`'s mistyped columns (`payment_date`/`payor`/`receipt_num` declared `int` but used as date/text).

### Later
- [ ] Move trigger-based notification logic (`newUser`, `newPermit`, etc.) into explicit application code so notification rules are readable/testable outside the DB, and unify `notif`/`notif_user` into one table with a `recipient_type` discriminator.
- [ ] Unify `violations`/`violations2` (member/non-member) into one table with a nullable `permit_id` and nullable respondent fields, removing the parallel-table split.
- [ ] Deduplicate the three PDO/mysqli connection wrapper classes (`Connection`/`Connection2`/`Connection3`) and the mixed PDO+mysqli usage app-wide — pick one DB API.
- [ ] Extract the municipality→barangay lookup lists (currently hardcoded in JS in 3+ separate files) into one shared, data-driven config/table.

---

## 3. Tech stack / libraries / frameworks

Two independent tracks exist here — pick based on appetite for a rewrite vs. incremental hardening. They are not mutually exclusive: the "harden in place" items are worth doing even if a rewrite is planned, since they reduce risk while the rewrite is in flight.

### Now — harden in place (no rewrite required)
- [ ] Remove the unused `league/oauth2-google` composer dependency (declared, never wired to a working login).
- [ ] Deduplicate the two coexisting jQuery versions (3.5.1 slim + 3.6.0) and the mixed local-vendor/CDN Bootstrap copies — pick one version of each, load once.
- [ ] Delete dead/experimental code paths that reference nonexistent tables/schemas (`sample/`, `bmstables/`, `admin2/`, `chart.html`) so they stop being candidates for accidental re-linking.

### Next — rewrite target: decided
- [x] **Stack confirmed: Next.js** (App Router, server actions/route handlers, built-in bundler, TypeScript, Tailwind) — no separate Vite setup. Decided 2026-08-01 over Laravel and a plain Vite+React SPA, for three reasons specific to this app:
  - The public pages (species catalog, contact, login/register) are good SSG/ISR candidates — near-zero server load for park visitors.
  - Serverless/edge deployment scales horizontally without managing servers, which matters more here than raw PHP-vs-Node runtime speed at this app's actual traffic scale.
  - A future mobile app (React Native/Expo) can share TypeScript types, Zod validation schemas, and the API layer (Next.js route handlers) with the web app — Laravel would mean a fully separate PHP backend + JS mobile client with no shared code.
  - Tradeoff accepted: steeper initial learning curve than Laravel for a PHP-only team, and more manual wiring for ORM/auth/mailer than Laravel's batteries-included scaffolding.
- [ ] Pick an ORM with parameterized queries and migrations by default (Prisma or Drizzle) to replace hand-written PDO/mysqli SQL and get FK/constraint safety "for free."
- [ ] Pick a validation library (Zod) shared between the Next.js API layer and a future mobile client.
- [ ] Pick a server-side PDF generation library (e.g. `@react-pdf/renderer` or Puppeteer-based HTML→PDF) to replace client-side jsPDF+html2canvas for permit documents/ID cards — more reliable rendering, no client CPU/memory cost, no layout drift across browsers.
- [ ] Pick a modern transactional mailer (Resend, Postmark, or Nodemailer+SMTP) to replace PHPMailer, with credentials in environment variables.

### Later — full rewrite execution
- [ ] Follow the domain model, route structure, and feature-parity checklist already defined in [PROJECT_DOCUMENTATION.md §9](./PROJECT_DOCUMENTATION.md#9-recommendations-for-the-nextjstypescriptvitetailwind-rewrite).
- [ ] Introduce TanStack Table (or equivalent) for admin data tables with search/filter, replacing the DataTables+jQuery bundle.
- [ ] Introduce Chart.js-via-React (react-chartjs-2) or a lighter charting lib fetched client-side via API routes, replacing server-rendered-include charts.

---

## 4. Experience & performance

### Now
- [ ] Add basic client-side validation feedback (inline errors, disabled double-submit on approve/settle buttons) — currently full-page-reload forms with no loading/error states.
- [ ] Compress/lazy-load the `uploaded_img/` assets (ID card backgrounds, species photos, profile pics) — no evident optimization pipeline today.
- [ ] Standardize on one Bootstrap version/CDN vs. local — inconsistent versions likely cause visual regressions and duplicate CSS payload today.

### Next
- [ ] Replace full-page-reload workflows (every admin action reloads the entire page) with AJAX/fetch-based partial updates — the codebase already has files named as if this were the intent (`getData.php`, `chart.php`, `pie.php`) but none actually fetch client-side; this is the single biggest perceived-performance win available without a full rewrite.
- [ ] Add pagination/server-side filtering to admin list views (permits, violations, users) instead of loading full tables into DataTables client-side.
- [ ] Add loading and empty/error states across list and form views — currently silent on failure.

### Later (naturally follows the rewrite)
- [ ] Move to React Server Components / API-route data fetching (Next.js) or React Query (Vite SPA) for real client-side interactivity, replacing full reloads entirely.
- [ ] Responsive/mobile pass — current Bootstrap usage is desktop-oriented; fisherfolk applicants are a plausible mobile-first user base worth designing for explicitly.
- [ ] Accessibility pass (form labels, contrast, keyboard nav) once the interaction model stabilizes post-rewrite — premature before the underlying markup/framework is settled.

---

## 5. New feature: BMS sightings map & reporting

Not a fix to an existing flow — new capability, planned for the rewrite. Goal: track bird/fish migration and sighting patterns two ways — geographically (a map, below) and over time (day/week/month/year/custom date range, below). Decided 2026-08-01.

> Terminology note: "survey" in this app means a user submitting a sighting record — it is not a separate, more-formal entity from a regular sighting. There is no distinct `surveys` table; `sightings` (one row per user-submitted sighting) is the survey record. This also explains the current app's broken "BMS Results" admin screen, which queries a nonexistent `survey` table — almost certainly just an inconsistent name for the real `bms`/`sightings` table, not evidence of a missing feature.

### Time-series aggregation (day/week/month/year/date range)
- **Never store pre-aggregated totals.** Every "sightings per week/month/year" view is computed from the raw `sightings` rows via `GROUP BY` on a truncated date — the same way the old `age` columns going stale taught us not to store derived values. A sighting added or corrected later must be reflected in every rollup automatically, which only holds if nothing is pre-summed.
- **Aggregate in SQL, not in the client.** One endpoint shape covers every granularity: `GET /sightings/summary?groupBy=day|week|month|year&from=&to=&species=`, doing the equivalent of `DATE_FORMAT(sighting_date, '%Y-%m')` (or day/week/year format strings) + `GROUP BY` + `SUM(quantity)` in the database. Never pull years of raw rows to the browser to sum client-side — fine in a demo, falls over once a few years of data accumulate.
- **Index for the common query shape**: `idx_sightings_species_date (sp_id, sighting_date)` (already in `schema.sql`) supports "trend for this one species over a date range," the most common report shape.
- **Add a rollup/materialized table only if it's actually needed later** — e.g. a `species_daily_counts` table updated by application code on write, if raw-row aggregation ever measurably slows down. Not built upfront; premature before there's a real performance problem to solve.
- **Visualization**: a per-species line/area chart across the chosen range for migration-pattern trends (faceting by `residency_status` — Resident vs. Migrant — is the natural split); a species-by-month heatmap as a later option for spotting seasonal migration windows across the whole catalog at once.

### Sightings map

### Design decisions
- **Users drop a precise pin on a map when submitting a sighting** (optionally pre-filled from device GPS, then draggable to adjust), rather than picking from a fixed list of known sites — chosen deliberately for migration-tracking accuracy over data-entry simplicity.
- **Municipality/barangay stays a separate required field**, not derived from the pin — avoids point-in-polygon geospatial lookups and keeps the existing municipality-level reporting (e.g. users-by-municipality chart) working unchanged.
- **`place` (free-text label) is kept alongside the pin**, not replaced by it — the pin is for the map, the label is for humans reading a list ("north shore near the fish cages").
- **Conservation-sensitive location masking**: `species.is_location_sensitive` (admin-set) forces public map views to round that species' coordinates to a coarse grid (~1km) instead of showing the exact pin, protecting rare/endangered species from poaching via precise location data — exact coordinates remain visible to PAMO staff. Modeled on eBird's "sensitive species" masking.
- **Server-side aggregation, not raw-pin dumping**: for a chosen date range, group sightings by location + species and render one marker per cluster (via marker clustering), rather than one pin per raw row — same "aggregate in SQL, not in the client" principle as the time-series views.
- **Bounding-box sanity check** on submit (reject/warn on coordinates far outside Naujan Lake/Oriental Mindoro) — cheap guard against mistaps and bad-faith submissions. Enforced at the application layer; the DB only sanity-checks that coordinates are valid lat/lng values at all (see `chk_sightings_coordinates` in `schema.sql`).

### Schema support (already in `schema.sql`)
- `sightings.latitude` / `sightings.longitude` (nullable `DECIMAL(9,6)`) — the user-dropped pin.
- `sightings.municipality_code` / `sightings.barangay_id` — separate from the pin, FK'd to the existing `municipalities`/`barangays` reference tables.
- `species.is_location_sensitive` — drives the masking behavior above.
- `idx_sightings_map (latitude, longitude, sighting_date)` — supports the map's date-range-filtered marker queries.

### Suggested stack (see [TECH_STACK_LIBRARIES.md](./TECH_STACK_LIBRARIES.md) for the full rationale)
- **react-leaflet** or **MapLibre GL** + OpenStreetMap tiles — free, no API key, no usage cap (ruled out Mapbox GL for this reason).
- **leaflet.markercluster** / **react-leaflet-cluster** for clustering nearby pins.
- Custom marker icons per species category (generic bird/fish icon), with optional per-species override.
- API shape: `GET /sightings/map?from=&to=&species=` → `{ lat, lng, species, totalQty }[]`, aggregated server-side, reusing the same query pattern as the time-series summary endpoint.

---

## 6. Suggested sequencing (if executing as one program of work)

| Phase | Focus | Depends on |
|---|---|---|
| 1 | Security "Now" items (credential rotation, SQLi fixes, login status check) | Nothing — start immediately |
| 2 | Data flow "Now" items (Socorro bug, settlement SQL bug, permit-number locking) | Phase 1 (shared files, avoid rework) |
| 3 | Tech stack "Now" items (dedupe jQuery/Bootstrap, remove dead deps/code) | Can run parallel to Phase 2 |
| 4 | Security + Data flow "Next" items (password hashing, real OTP, FKs, trigger narrowing) | Phases 1–3 |
| 5 | Rewrite kickoff on the confirmed Next.js stack (ORM, mailer, PDF lib per TECH_STACK_LIBRARIES.md) | Phase 4 stabilizes the current app enough to migrate from a known-good baseline |
| 6 | Full rewrite execution per PROJECT_DOCUMENTATION.md §9–10, including the BMS sightings map (§5 above) | Phase 5 |
| 7 | Experience & performance "Next"/"Later" items | Naturally delivered inside Phase 6, or earlier as a stopgap if the rewrite timeline slips |

Phases 1–3 are safe to do on the current PHP app with no framework decision required, and meaningfully de-risk everything after.
