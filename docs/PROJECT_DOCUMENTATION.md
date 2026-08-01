# NLNP-PAMO Online Permit Management and Database System (OPMDS)
Comprehensive technical documentation of the existing PHP application, written to support a full rewrite to **Next.js + TypeScript + Vite + Tailwind CSS**.

> Generated 2026-07-31 from a full read-through of the codebase (excluding `node_modules/`, `vendor/`, `tc/`, and `bootstrap/`, which are third-party libraries).

---

## 1. What this application is

This is **not** a generic business-permit system. It is the **NLNP-PAMO Online Permit Management and Database System**, built for the **Naujan Lake National Park – Protected Area Management Office** (a DENR/CENRO protected-area office in Oriental Mindoro, Philippines). This is confirmed directly in the UI text repeated on nearly every page ("Republic of the Philippines / Department of Environment and Natural Resources / Community Environment and Natural Resources Office / Naujan Lake National Park - Protected Area Management Office").

It serves **two combined domains** in one app:

1. **Fishing Permit registration/renewal** for fisherfolk operating in/around the park — apply → admin approves → permit number + ID card issued → violations tracked and fined.
2. **Biodiversity Monitoring System (BMS)** — a citizen-science wildlife-sighting log (species catalog is dominated by bird species: Grey Heron, Purple Heron, Great Egret, Asian Palm Swift, etc.).

Two user roles exist: `User` (fisherfolk/public) and `Admin` (PAMO staff), stored as a `role` string on a single `users` table.

---

## 2. Current tech stack

| Concern | Technology |
|---|---|
| Server language | PHP (procedural, no framework), mixed **PDO** and **mysqli** APIs |
| Database | MySQL/MariaDB (`nlnp` schema, InnoDB, utf8mb4), business logic partly in **SQL triggers** |
| Templating | Inline PHP mixed with HTML (`<?php ... ?>` blocks), no template engine |
| Routing | None — flat multi-page app, one `.htaccess` rule strips `.php` from URLs |
| CSS framework | Bootstrap (mixed local-vendor and CDN copies, inconsistent versions) |
| JS | jQuery (two versions coexist: 3.5.1 slim + 3.6.0), vanilla inline `<script>` per page |
| Tables | DataTables + Buttons + JSZip + pdfmake (PDF/Excel export) |
| Charts | Chart.js (CDN), rendered server-side via PHP `include`, not client-fetched |
| PDF/image export | jsPDF + html2canvas + FileSaver.js (client-side, triggered from inline scripts) |
| Email | PHPMailer (both Composer dependency and a duplicate vendored copy), Gmail SMTP |
| Auth | Session-based (`$_SESSION['user_id']` / `$_SESSION['admin_id']`), MD5 password hashing, no framework middleware |
| Dependencies declared but unused | `league/oauth2-google` (no working Google login anywhere) |

**No AJAX/fetch is used anywhere in the app**, despite file names suggesting it (`getData.php`, `chart.php`, `chart_bms.php`, `pie.php`). All "dynamic" content is rendered server-side via PHP `include` and full page reloads.

---

## 3. Directory map (current app)

```
public/          Anonymous entry points: index, login, register, bms (species catalog), contact, magic (debug dump)
admin/           Thin auth-guarded shells that include admin_pages/*
admin_pages/     Actual admin screens: dashboard, bms/bms2, users, permit, violations x3, message, notif, chart*.php, getData.php
admin_modal/     Modal partials + POST handlers (paired X.php / Xfunc.php) for approve/add/edit/reply/PDF/ID actions
admin2/          Abandoned duplicate contact/reply prototype (dead code, not linked from nav)
user/            Thin auth-guarded shells + OTP/email/mailer config
user_pages/      dashboard, bms (species+respond), pdb (permit/violations/payments dashboard)
user_modal/      pa.php (broken/legacy), pa_new.php (working new-permit form), respond.php (BMS sighting), ua.php
modal/           Third copy of permit view/PDF flow (used from user side)
sample/          Dead/experimental code, points at a different, non-existent DB schema — ignore
functions/       logout.php, register_func.php
bmstables/       Stray duplicate BMS report snippets, not linked from nav
inc/             class.php/class2.php/class3.php (3 duplicate PDO wrapper classes), config.php (PDO $conn), conf.php (mysqli $db), header.php, vendored JS/CSS libs, datatables bundle
uploaded_img/    File storage: id/ (ID card backgrounds per municipality), profile_pic/, res/ (static branding images), species/
cards.php, cards_ret.php, codes.php, script.php   Root-level orphaned/leaked-secret scratch files — do not port
nlnp.sql         Full DB schema + seed data + triggers
```

---

## 4. Database schema

Database `nlnp`, no declared foreign keys anywhere (all relations are implicit/app-enforced).

### `users`
Combined user+admin account table.
| Column | Type | Notes |
|---|---|---|
| user_id | int(20) PK | |
| lname, fname, mname | varchar(255) | |
| dob | date | |
| age | int(2) | |
| gender | varchar(10) | |
| mobile | varchar(11) | |
| municipality, barangay | varchar(50) | |
| religion, nationality | varchar(255) | |
| email | varchar(255) | |
| username | varchar(20) | |
| password | varchar(255) | **MD5 hash, unsalted** |
| image | varchar(255) | profile pic filename |
| user_status | varchar(10) default 'Pending' | Pending / Active / Inactive — **not enforced at login** |
| date_created | datetime(6) | |
| role | varchar(10) default 'User' | 'User' / 'Admin' |
| otp | varchar(6) nullable | weak deterministic OTP, see §6 |

Triggers: `newUser` (AFTER INSERT → notif "New User"), `activeUser` (AFTER UPDATE, fires on **any** update, not just status change → notif_user "Activated User").

### `permit2`
The fishing-permit / vessel-registration record — core business entity. (Note: an older `permit` table is referenced by dead code but does not exist in the live schema — a real inconsistency.)
| Column | Type | Notes |
|---|---|---|
| permit_id | int(10) PK | |
| permit_num | varchar(12) default 'M-YYYY-0000' | composed from pnum1+pnum2+pnum3 |
| pnum1 | varchar(2) default 'M' | municipality code letter (N/V/S/P) |
| pnum2 | date | year component |
| pnum3 | varchar(4) default '0000' | sequence, per municipality |
| permit_status | varchar(50) default 'Pending' | |
| lname, fname, mname | varchar(255) | |
| municipality, barangay | varchar(255) | |
| dob, age, gender | | |
| mobile | varchar(11) | |
| religion, nationality | | |
| contact_person, relationship, contact_mobile | | emergency contact |
| reg_type | varchar(255) | 'New' / 'Renewal' |
| v_type, v_use, v_mat | varchar(255) | vessel type/use/material |
| fgear_used | varchar(255) | fishing gear |
| v_length, v_breadth, gross_tonnage, net_tonnage, hp, speed | varchar(255) | vessel specs |
| engine_make | varchar(255) default 'NONE' | |
| serial_num | varchar(255) default 'N/A' | |
| curreg_date, curreg_exp | date | current registration validity |
| curreg_iss | varchar(255) | |
| cg_num | varchar(255) | coastguard registration number |
| appl_date | timestamp default now | |
| user_id | int(50) | → users.user_id |
| approved_date | date | |
| id_status | varchar(50) default 'Unreleased' | Unreleased / Released |

Triggers: `newPermit` (AFTER INSERT → notif "New Permit"), `approvePermit` (AFTER UPDATE, fires on **any** update → notif_user "Permit Approved" — over-broad).

### `species`
Wildlife catalog for BMS.
sp_id PK, eng_name, local_name, sc_name (scientific name), category, searca_1997/villamor_2006/mbcfi_2011 (historical survey reference codes), photo_credit, conservation_status, residency_status ('Resident'/'Migrant'), image.

### `bms`
A logged wildlife sighting. bms_id PK, bms_date, respondent, sp_id (→species), qty, place, note.

### `violations`
Violations by registered permit holders. v_id PK, vcat_id (→v_category), permit_id (→permit2), user, date, details, v_status default 'Pending' ('Pending'/'Settled'), payment_amt, payment_date, payor, receipt_num.

### `violations2`
Violations by non-members (no account). v_id PK, vcat_id (→v_category), name, address (free text, no FK), date, v_status, details, payment_amt, payment_date, payor, receipt_num.
**Schema bug**: `payment_date`, `payor`, `receipt_num` are declared as `int` in this table though used as date/text — fix in rewrite.

### `v_category`
Violation type catalog. vcat_id PK, v_name, v_details, penalty (free text description, not a fixed amount).

### `payment`
payment_id PK, payment_amt, payment_date, payor, receipt_num, v_id (→violations). Lightly used — most payment fields are duplicated directly on `violations`/`violations2`.

### `messages`
Public contact-form inbox. mess_id PK, name, email, message, date, mess_status default 'Unread'.

### `reply`
Admin replies to messages. reply_id PK, mess_id (→messages), reply, date, reply_status default 'Unread'.

### `notif` / `notif_user`
Admin-facing and user-facing notification feeds, populated exclusively by the DB triggers listed above (not directly inserted by app code). notif: notif_id, notif_description, user_id, date, notif_status default 'Pending', permit_id nullable. notif_user: same shape plus permit_id nullable, notif_status is int(50) (inconsistent typing vs `notif`).

---

## 5. Authentication & session flow

- Plain `session_start()` + `$_SESSION`, no framework. Two parallel flags: `$_SESSION['user_id']` and `$_SESSION['admin_id']`. Every protected page re-implements its own guard — no central middleware.
- **Registration** (`public/register.php` → `functions/register_func.php`): collects profile + username/password/photo, checks username uniqueness, hashes password with MD5. New users start `user_status='Pending'`.
- **Login** (`public/login.php`): looks up `users` by username + MD5(password); branches on `role` to set `admin_id` → admin dashboard, or `user_id` → user dashboard. **Bug**: `user_status` is never checked at login, so Pending accounts can already sign in.
- **Logout**: `session_unset()` + `session_destroy()`.
- **Password recovery / OTP** (`user/recovery.php` → `user/email.php` → `user/pw_change.php`): OTP is computed as `substr(hexdec(hash('adler32', $email.'hehehe')), 0, 6)` — **deterministic per email, not random or expiring** (a real, replayable weakness). OTP verification also isn't scoped to the requesting email (any valid OTP validates the form). **This must not be ported as-is** — the rewrite should use a random, single-use, time-limited OTP or a signed token link.
- `public/magic.php` is a leftover session-dump debug page; `admin_modal/magic.php` is an unrelated permit-ID redirect stub. **There is no real magic-link login anywhere in the app.**
- `league/oauth2-google` is declared as a dependency but never wired to any working login flow — treat as unused.

---

## 6. Core business workflows

### Fishing permit: apply → approve → issue

1. **Apply**: user fills vessel/personal details in `user_modal/pa_new.php` (new) or the renewal path (`reg_type='Renewal'`), inserts into `permit2` under their `user_id`. Trigger creates an admin notification.
2. **Review**: admin lists all permits (status filter, DataTables PDF export) in `admin_pages/permit.php`. Actions per row: View (PDF), Approve (modal), generate ID card.
3. **Approve** (`admin_modal/approvefunc.php`): sets status, computes `permit_num` = municipality code + year + next sequence (`MAX(pnum3)+1`, zero-padded — **not safe under concurrent approvals, no locking**), sets registration dates (`curreg_exp` = +1 year), marks `id_status='Released'`, emails the applicant via PHPMailer. **Known bug**: the Socorro branch queries a legacy non-existent `permit` table instead of `permit2` — Socorro permit numbering is currently broken.
4. **Document generation**: two separate implementations render the same data — a full permit PDF (`admin_modal/permit_pdf.php`, jsPDF+html2canvas) and a wallet ID card PNG (`admin_modal/permitid.php`, html2canvas+FileSaver, background image keyed by municipality: naujan/victoria/socorro/pola). A third near-duplicate exists under `modal/` for the user-facing view. **Consolidate to one implementation in the rewrite.**
5. **Violations**: separate flows for permit-holders (`violations`, linked to `permit2`) vs non-members (`violations2`, free-text identity). Settlement sets `v_status='Settled'` + payment fields. The non-member settlement handler has a **SQL syntax bug** (stray trailing comma) and uses raw string interpolation (SQL-injection risk) instead of bound parameters — do not port as-is.
6. **User visibility**: `user_pages/pdb.php` shows the logged-in user their own permit/violation/payment history. Its payment-history join has a likely bug (`JOIN permit2 ON permit2.permit_id = payment.v_id` conflates two unrelated ID columns) — verify/redesign this join in the rewrite rather than porting it.

### Biodiversity Monitoring (BMS)

- Public/users browse the species catalog and submit sightings via a modal (`user_modal/respond.php`) → inserts into `bms`.
- Admin manages the species catalog (CRUD + image upload).
- Reporting: results log, summary aggregation (by species + month), and a Chart.js bar chart of totals by species. Note: the "BMS Results" admin view currently queries a nonexistent `survey` table — broken, don't port; the *sightings log* itself is the `bms` table and works fine.

---

## 7. Third-party integrations

- **PHPMailer** — SMTP via Gmail (`smtp.gmail.com:587`, STARTTLS), used for OTP emails and permit-approval notifications. **A live Gmail app password and a raw Google OAuth2 token/secret transcript are committed in plaintext in root `codes.php`.** These must be rotated and the file excluded from the rewrite/repo history — flagging this as a genuine leaked-credential issue, not just a style note.
- **jsPDF** — client-side HTML→PDF conversion for the permit document; also powers DataTables' PDF export button on most admin list pages.
- **html2canvas + FileSaver.js** — rasterizes the fisherfolk ID card DOM node to a downloadable PNG.
- **Chart.js** — three small charts (users-by-municipality bar, BMS-totals-by-species bar, and an unused dummy pie chart), all rendered server-side via PHP `include`, never fetched client-side.
- **league/oauth2-google** — declared, unused.

---

## 8. Known issues / technical debt (do not carry into rewrite)

- Unsalted MD5 password hashing.
- Deterministic, non-expiring, improperly-scoped OTP for password reset.
- `user_status='Pending'` not enforced at login.
- Leaked SMTP credentials and OAuth2 tokens committed in `codes.php` — rotate immediately, exclude file.
- Mixed PDO/mysqli usage across the codebase; three duplicate DB-connection classes (`Connection`/`Connection2`/`Connection3`) that exist solely to dodge PHP class-redeclaration errors.
- No foreign key constraints anywhere — all referential integrity is app-enforced only.
- Dead/broken code referencing tables that don't exist in the live schema: `permit` (legacy, superseded by `permit2`), `survey`, `chat`, `message` (singular).
- `violations2` has wrong column types (`payment_date`/`payor`/`receipt_num` declared `int`).
- Duplicate/triplicate implementations of the same feature: permit PDF/ID generation (`admin_modal/`, `modal/`, `sample/`), message reply handling (`admin_modal/read_message.php` vs `reply_func.php` vs `admin2/`).
- SQL injection risk in `violation2_updatefunc.php` (raw string interpolation) and in parts of `user_pages/pdb.php` (session-derived `$user_id` interpolated directly into SQL in places).
- Directories/files that are dead weight and should **not** be ported: `sample/`, `bmstables/`, `admin2/`, `cards.php`, `cards_ret.php`, `codes.php`, `script.php`, `chart.html`.
- Barangay lookup lists (per municipality: Naujan, Victoria, Socorro, Pola) are hardcoded in JS in at least 3 separate files — should become a single shared config/lookup table in the rewrite.
- No AJAX anywhere — every "dynamic" view is a full page reload; the rewrite's move to React/Next.js is a genuine architectural upgrade here, not just a reskin.

---

## 9. Recommendations for the Next.js/TypeScript/Vite/Tailwind rewrite

> **Decided 2026-08-01: Next.js** (App Router, built-in bundler, no separate Vite setup) — chosen over Laravel and a Vite+React SPA. Rationale and tradeoffs recorded in [IMPROVEMENT_PLAN.md §3](./IMPROVEMENT_PLAN.md#3-tech-stack--libraries--frameworks): SSG/ISR fit for the public pages, serverless horizontal scaling, and shared TypeScript/API code with a possible future React Native mobile app. The App Router / file-based routing and server actions described below are the confirmed target, not a hypothetical.

### Suggested domain model (clean rewrite of the schema)
- `users` — split `role` into a proper enum with a **third tier, `Staff`** (Admin/Staff/User — see [IMPROVEMENT_PLAN.md §1](./IMPROVEMENT_PLAN.md#role-model-admin--staff--user) for the permission matrix), not just the original binary User/Admin; salted password hashing (bcrypt/argon2); explicit `status` enum enforced at login.
- `permits` — single table (retire the `permit`/`permit2` naming confusion), with a separate `permit_sequences` table (or a DB sequence/transaction with row locking) to safely generate `permit_num` without races.
- `species`, `sightings` (rename `bms` to something descriptive), `violations` (unify member/non-member into one table with a nullable `permit_id` and a nullable `respondent_name`/`respondent_address` for non-members, replacing the `violations`/`violations2` split), `violation_categories`, `payments`, `messages`, `replies`, `notifications` (single table with a `recipient_type` discriminator, replacing `notif`/`notif_user`).
- Add real foreign keys and check constraints — none exist today.
- Move the trigger-based notification logic (`newUser`, `activeUser`, `newPermit`, `approvePermit`) into explicit application code (API route handlers / server actions) — fixing the "fires on any update" over-broad trigger bug in the process.

### Suggested route structure (if Next.js App Router)
- `/` (public landing), `/login`, `/register`, `/bms` (public species catalog + contact)
- `/admin/dashboard`, `/admin/permits/[id]`, `/admin/users/[id]`, `/admin/violations`, `/admin/bms`, `/admin/messages` — Admin only.
- `/staff/permits`, `/staff/permits/[id]` — Staff-accessible subset: view + approve/decline permit registration and renewal only, per the role model in [IMPROVEMENT_PLAN.md §1](./IMPROVEMENT_PLAN.md#role-model-admin--staff--user).
- `/account/dashboard`, `/account/permits`, `/account/bms`, `/account/profile` — User.
- Replace the current `$_SESSION` "param bag" pattern (e.g. `$_SESSION['drugs']` holding a permit ID to pass to the next page) with real dynamic route segments and server actions/API routes.

### Feature parity checklist
- [ ] Auth: registration, login, logout, secure password reset (random expiring OTP or signed token link), role-based access across all three tiers (Admin/Staff/User)
- [ ] Fishing permit application (new + renewal), single canonical approval workflow, safe sequential permit-number generation
- [ ] Permit document PDF generation and ID card generation (consolidate to one implementation each, likely server-side PDF generation instead of client-side jsPDF/html2canvas)
- [ ] Violations tracking (unified member/non-member model), payment/settlement recording
- [ ] Species catalog CRUD + image upload
- [ ] BMS sighting submission + reporting (results log, summary by species/month, chart)
- [ ] Admin notifications feed, user notifications feed
- [ ] Contact form + admin reply (single implementation, replacing the 3 duplicate flows)
- [ ] Email sending (OTP, approval notices) via a modern mailer (Resend/Nodemailer), with credentials in environment variables, not committed to source
- [ ] Municipality→barangay lookup as shared, data-driven config (not hardcoded per-file JS)
- [ ] Admin data tables with search/filter/PDF-export equivalent (e.g. TanStack Table + a PDF export lib)

### Security items to fix, not replicate
- Salted password hashing (bcrypt/argon2) instead of MD5.
- Random, single-use, expiring OTP correctly scoped to the requesting account.
- Enforce account status (Pending/Active/Inactive) at login.
- Parameterized queries everywhere (this is close to free with an ORM like Prisma/Drizzle).
- Rotate the leaked Gmail app password and OAuth2 credentials found in `codes.php` before/independent of the rewrite — that file should not be migrated.
- Server-side file-type/MIME validation for uploads (profile pictures, species photos), not just client-side extension checks.

---

## 10. File inventory reference (for migration cross-checking)

Working, non-dead flows to use as the source of truth when porting each feature (ignore any duplicate/dead counterpart not listed here):

| Feature | Canonical source files |
|---|---|
| Login/Register/Logout | `public/login.php`, `public/register.php`, `functions/register_func.php`, `functions/logout.php` |
| Password reset | `user/recovery.php`, `user/email.php`, `user/pw_change.php` (logic needs a security rewrite, not a literal port) |
| Permit application | `user_modal/pa_new.php` |
| Permit review/approval | `admin_pages/permit.php`, `admin_modal/approve.php` + `approvefunc.php` |
| Permit PDF | `admin_modal/permit_pdf.php` |
| Permit ID card | `admin_modal/permitid.php` (via `admin_modal/magic.php` redirect) |
| Violations (member) | `admin_pages/violations.php`, `admin_modal/add_viol.php`/`add_violfunc.php`, `violation_update.php`/`violation_updatefunc.php` |
| Violations (non-member) | `admin_pages/violations2.php`, `admin_modal/add_viol2.php`/`add_viol2func.php` (fix the buggy settlement SQL, don't port it) |
| Violation categories | `admin_pages/violations3.php`, `admin_modal/add_categ.php`, `violation3_update.php` |
| Species catalog | `admin_pages/bms.php`, `admin_modal/add_species.php`/`edit_species.php` |
| BMS sightings | `user_modal/respond.php`/`respondfunc.php`, `admin_pages/bms2.php` (fix the `survey`-table bug) |
| User permit/violation/payment dashboard | `user_pages/pdb.php` (redesign the payment join, don't port as-is) |
| Contact form + admin reply | `public/contact.php`, `admin_modal/read_message.php` + `reply_func.php` |
| Admin dashboard stats/charts | `admin_pages/db.php`, `chart.php`, `chart_bms.php` |
| Notifications | `admin_pages/notif.php` (currently DB-trigger driven; move to app logic) |

Do not port: `sample/`, `admin2/`, `bmstables/`, `cards.php`, `cards_ret.php`, `codes.php`, `script.php`, `chart.html`, `user_modal/pa.php`, `modal/*` (superseded by `admin_modal/*`).
