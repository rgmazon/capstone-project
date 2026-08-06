-- NLNP-PAMO OPMDS — Improved schema (v2)
-- MySQL 8.0+ / MariaDB 10.5+ compatible.
--
-- Replaces `nlnp.sql` (the original dump). Structure only — no seed/demo rows,
-- except the small set of static reference tables (municipalities, barangays,
-- violation categories) the app cannot function without.
--
-- Design changes vs. the original schema, and why:
--   - Every FK is a real FK (`FOREIGN KEY ... REFERENCES`) — the original schema
--     had zero FK constraints; referential integrity was entirely app-enforced.
--   - Indexes added on every FK column and every column used as a list/report
--     filter (status, dates) — the original schema had no indexes beyond PKs.
--   - Money is `DECIMAL(10,2)`, not `VARCHAR` — the original stored amounts as
--     strings (one seed row even had a thousands separator baked into the value).
--   - Status/enum-shaped columns use SQL `ENUM` instead of free-text `VARCHAR`,
--     so an accidental typo can't silently create a new unrecognized status.
--   - `users.username` and `users.email` are UNIQUE — the original had neither,
--     and its seed data already had the same email on 3 different accounts.
--   - `age` columns are dropped from `users`/`permits` — derive from `dob` in
--     the application layer instead of storing a value that goes stale.
--   - `violations` + `violations2` (member / non-member) are unified into one
--     `violations` table with a nullable `permit_id` and nullable respondent
--     fields — same shape, no more parallel-table drift.
--   - `notif` + `notif_user` are unified into one `notifications` table with a
--     `recipient_type` discriminator.
--   - The old `newUser`/`activeUser`/`newPermit`/`approvePermit` triggers are
--     NOT ported. `activeUser`/`approvePermit` fired on *any* row UPDATE, not
--     just the status-changing one — confirmed over-broad in the original data
--     (repeated duplicate "Activated User" notifications from unrelated edits).
--     Notification rows should be inserted explicitly by application code.
--   - `permit_sequences` is new: one row per (municipality, year), incremented
--     atomically (`SELECT ... FOR UPDATE` or `INSERT ... ON DUPLICATE KEY
--     UPDATE`) to generate `permit_num` safely under concurrent approvals —
--     the original used an un-locked `MAX(pnum3)+1`.
--   - `password_reset_tokens` is new, replacing the `users.otp` column — a
--     hashed, single-use, expiring, per-user token instead of a deterministic,
--     reusable, unscoped 6-digit code.
--   - `municipalities`/`barangays` replace free-text municipality/barangay
--     columns duplicated (and hardcoded in JS) across the original app.
--   - `sightings` gains `latitude`/`longitude` (user-dropped map pin) plus
--     `municipality_code`/`barangay_id`, and `species` gains
--     `is_location_sensitive` — added to support the planned sightings-map
--     feature (see IMPROVEMENT_PLAN.md §6). The precise pin drives the map;
--     municipality/barangay stay separate so existing municipal-level
--     reporting never needs point-in-polygon geospatial lookups.
--
-- Migration note: existing data must be de-duplicated (esp. `users.email`)
-- and backfilled into this shape before the UNIQUE/FK constraints below can
-- be applied to real data — this file defines the target structure, not a
-- transform of the old rows.

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- --------------------------------------------------------
-- Reference data: municipalities / barangays
-- --------------------------------------------------------

CREATE TABLE municipalities (
  code          CHAR(1)      NOT NULL,      -- permit-numbering prefix: N/V/S/P
  name          VARCHAR(50)  NOT NULL,
  PRIMARY KEY (code),
  UNIQUE KEY uq_municipalities_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO municipalities (code, name) VALUES
  ('N', 'Naujan'),
  ('V', 'Victoria'),
  ('S', 'Socorro'),
  ('P', 'Pola');

CREATE TABLE barangays (
  barangay_id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  municipality_code CHAR(1)      NOT NULL,
  name              VARCHAR(100) NOT NULL,
  PRIMARY KEY (barangay_id),
  UNIQUE KEY uq_barangays_muni_name (municipality_code, name),
  CONSTRAINT fk_barangays_municipality
    FOREIGN KEY (municipality_code) REFERENCES municipalities (code)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------
-- users
-- --------------------------------------------------------

CREATE TABLE users (
  user_id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  lname             VARCHAR(100)    NOT NULL,
  fname             VARCHAR(100)    NOT NULL,
  mname             VARCHAR(100)    NULL,
  dob               DATE            NOT NULL,
  gender            ENUM('Male','Female','Other') NOT NULL,
  mobile            VARCHAR(11)     NOT NULL,
  municipality_code CHAR(1)         NOT NULL,
  barangay_id       INT UNSIGNED    NOT NULL,
  religion          VARCHAR(100)    NULL,
  nationality       VARCHAR(50)     NOT NULL DEFAULT 'Filipino',
  email             VARCHAR(255)    NOT NULL,
  username          VARCHAR(30)     NOT NULL,
  password_hash     VARCHAR(255)    NOT NULL,   -- bcrypt/argon2, never MD5
  profile_image     VARCHAR(255)    NULL,
  status            ENUM('Pending','Active','Inactive') NOT NULL DEFAULT 'Pending',
  -- Three-tier role model (see IMPROVEMENT_PLAN.md §1 "Role model"), replacing
  -- the original app's binary User/Admin split. Admin: full control. Staff:
  -- permit workflow only (view/approve/decline registration & renewal). User:
  -- the public/fisherfolk account type.
  role              ENUM('User','Staff','Admin') NOT NULL DEFAULT 'User',
  created_at        DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at        DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (user_id),
  UNIQUE KEY uq_users_username (username),
  UNIQUE KEY uq_users_email (email),
  KEY idx_users_status (status),
  KEY idx_users_municipality (municipality_code),
  CONSTRAINT fk_users_municipality
    FOREIGN KEY (municipality_code) REFERENCES municipalities (code)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_users_barangay
    FOREIGN KEY (barangay_id) REFERENCES barangays (barangay_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Replaces the reusable `users.otp` column: one row per requested reset,
-- hashed token, single-use (`used_at`), expiring (`expires_at`).
CREATE TABLE password_reset_tokens (
  token_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id      BIGINT UNSIGNED NOT NULL,
  token_hash   CHAR(64)        NOT NULL,   -- sha256 hex of the emailed token
  expires_at   DATETIME        NOT NULL,
  used_at      DATETIME        NULL,
  created_at   DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (token_id),
  UNIQUE KEY uq_password_reset_token_hash (token_hash),
  KEY idx_password_reset_user (user_id),
  CONSTRAINT fk_password_reset_user
    FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------
-- permits (formerly `permit2`; `permit` legacy name retired)
-- --------------------------------------------------------

-- One row per (municipality, year); `last_sequence` incremented atomically
-- to generate `permit_num` without the original's unlocked `MAX()+1` race.
CREATE TABLE permit_sequences (
  municipality_code CHAR(1)     NOT NULL,
  permit_year       SMALLINT UNSIGNED NOT NULL,
  last_sequence     INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (municipality_code, permit_year),
  CONSTRAINT fk_permit_sequences_municipality
    FOREIGN KEY (municipality_code) REFERENCES municipalities (code)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE permits (
  permit_id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  permit_num            VARCHAR(12)     NULL,       -- NULL until approved & assigned
  municipality_code     CHAR(1)         NOT NULL,    -- drives permit_num prefix
  permit_year           SMALLINT UNSIGNED NOT NULL,
  sequence_num          INT UNSIGNED    NULL,        -- assigned from permit_sequences on approval
  status                ENUM('Pending','Approved','Rejected','Expired') NOT NULL DEFAULT 'Pending',
  reg_type              ENUM('New','Renewal') NOT NULL,

  user_id               BIGINT UNSIGNED NOT NULL,    -- applicant account

  -- Applicant snapshot at time of application (can differ from live user profile)
  lname                 VARCHAR(100)    NOT NULL,
  fname                 VARCHAR(100)    NOT NULL,
  mname                 VARCHAR(100)    NULL,
  dob                   DATE            NOT NULL,
  gender                ENUM('Male','Female','Other') NOT NULL,
  mobile                VARCHAR(11)     NOT NULL,
  applicant_municipality_code CHAR(1)   NOT NULL,
  applicant_barangay_id INT UNSIGNED    NOT NULL,
  religion              VARCHAR(100)    NULL,
  nationality           VARCHAR(50)     NOT NULL DEFAULT 'Filipino',

  contact_person        VARCHAR(255)    NOT NULL,
  contact_relationship  VARCHAR(100)    NOT NULL,
  contact_mobile        VARCHAR(11)     NOT NULL,

  vessel_type           VARCHAR(100)    NOT NULL,
  vessel_use            VARCHAR(100)    NOT NULL,
  vessel_material       VARCHAR(100)    NOT NULL,
  fishing_gear          VARCHAR(255)    NULL,
  vessel_length_m       DECIMAL(6,2)    NULL,
  vessel_breadth_m      DECIMAL(6,2)    NULL,
  gross_tonnage         DECIMAL(8,2)    NULL,
  net_tonnage           DECIMAL(8,2)    NULL,
  horsepower            DECIMAL(8,2)    NULL,
  speed_knots           DECIMAL(6,2)    NULL,
  engine_make           VARCHAR(100)    NOT NULL DEFAULT 'NONE',
  serial_num            VARCHAR(100)    NOT NULL DEFAULT 'N/A',

  current_reg_date      DATE            NULL,
  current_reg_expiry    DATE            NULL,
  current_reg_issued_at VARCHAR(255)    NULL,
  coastguard_num        VARCHAR(100)    NULL,

  applied_at            TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  approved_at           DATETIME        NULL,
  id_card_status        ENUM('Unreleased','Released') NOT NULL DEFAULT 'Unreleased',

  created_at            DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at            DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),

  PRIMARY KEY (permit_id),
  UNIQUE KEY uq_permits_permit_num (permit_num),
  KEY idx_permits_user (user_id),
  KEY idx_permits_status (status),
  KEY idx_permits_municipality_year (municipality_code, permit_year),
  CONSTRAINT fk_permits_user
    FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_permits_municipality
    FOREIGN KEY (municipality_code) REFERENCES municipalities (code)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_permits_applicant_municipality
    FOREIGN KEY (applicant_municipality_code) REFERENCES municipalities (code)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_permits_applicant_barangay
    FOREIGN KEY (applicant_barangay_id) REFERENCES barangays (barangay_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------
-- violations (unifies `violations` + `violations2`)
-- --------------------------------------------------------

CREATE TABLE violation_categories (
  vcat_id           INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  name              VARCHAR(255)  NOT NULL,
  details           TEXT          NULL,
  penalty_amount    DECIMAL(10,2) NULL,       -- fixed-amount penalties
  penalty_details   VARCHAR(255)  NULL,       -- free-text penalties (e.g. jail term)
  PRIMARY KEY (vcat_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE violations (
  v_id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  vcat_id           INT UNSIGNED    NOT NULL,
  permit_id         BIGINT UNSIGNED NULL,     -- NULL for non-member violations
  respondent_name   VARCHAR(255)    NULL,     -- required only when permit_id IS NULL
  respondent_address VARCHAR(255)   NULL,     -- required only when permit_id IS NULL
  violation_date    DATE            NOT NULL,
  details           TEXT            NULL,
  status            ENUM('Pending','Settled') NOT NULL DEFAULT 'Pending',
  created_at        DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at        DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (v_id),
  KEY idx_violations_permit (permit_id),
  KEY idx_violations_vcat (vcat_id),
  KEY idx_violations_status (status),
  CONSTRAINT fk_violations_vcat
    FOREIGN KEY (vcat_id) REFERENCES violation_categories (vcat_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_violations_permit
    FOREIGN KEY (permit_id) REFERENCES permits (permit_id)
    ON UPDATE CASCADE ON DELETE SET NULL
  -- Note: a CHECK(permit_id IS NOT NULL OR respondent_name IS NOT NULL) constraint
  -- was removed here — MariaDB (error 1901) rejects a CHECK referencing a column
  -- that also has an ON DELETE SET NULL foreign key action. Enforce this rule at
  -- the application layer instead.
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE payments (
  payment_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  v_id            BIGINT UNSIGNED NOT NULL,
  amount          DECIMAL(10,2)   NOT NULL,   -- was VARCHAR in the original schema
  payment_date    DATE            NOT NULL,
  payor           VARCHAR(255)    NOT NULL,
  receipt_num     VARCHAR(50)     NOT NULL,
  created_at      DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (payment_id),
  UNIQUE KEY uq_payments_receipt_num (receipt_num),
  KEY idx_payments_violation (v_id),
  CONSTRAINT fk_payments_violation
    FOREIGN KEY (v_id) REFERENCES violations (v_id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------
-- Biodiversity Monitoring (species catalog + sightings)
-- --------------------------------------------------------

CREATE TABLE species (
  sp_id                INT UNSIGNED NOT NULL AUTO_INCREMENT,
  eng_name             VARCHAR(255) NOT NULL,
  local_name           VARCHAR(255) NULL,
  scientific_name      VARCHAR(150) NOT NULL,
  category             VARCHAR(50)  NOT NULL,
  searca_1997_ref      VARCHAR(50)  NULL,
  villamor_2006_ref    VARCHAR(50)  NULL,
  mbcfi_2011_ref       VARCHAR(50)  NULL,
  photo_credit         VARCHAR(100) NULL,
  conservation_status  VARCHAR(100) NULL,
  residency_status     ENUM('Resident','Migrant') NULL,
  image                VARCHAR(255) NULL,
  -- When true, public-facing map views must round this species' sighting
  -- coordinates to a coarse grid (e.g. ~1km) instead of showing the exact
  -- pin — protects rare/endangered species from poaching via precise
  -- location data (the same problem eBird's "sensitive species" masking
  -- solves). Exact coordinates remain visible to PAMO staff regardless.
  is_location_sensitive TINYINT(1)  NOT NULL DEFAULT 0,
  created_at           DATETIME(6)  NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at           DATETIME(6)  NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (sp_id),
  UNIQUE KEY uq_species_scientific_name (scientific_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Renamed from `bms` — the abbreviation collided confusingly with the
-- "BMS" (Biodiversity Monitoring System) feature name itself.
CREATE TABLE sightings (
  sighting_id       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sighting_date     DATE            NOT NULL,
  respondent        VARCHAR(255)    NOT NULL,
  sp_id             INT UNSIGNED    NOT NULL,
  quantity          INT UNSIGNED    NOT NULL DEFAULT 1,
  place             VARCHAR(255)    NOT NULL,   -- free-text human-readable label, kept alongside the pin
  -- Exact user-dropped map pin. Nullable: older/imported rows or
  -- non-map submission paths may not have one; the map view simply
  -- skips sightings with no coordinates rather than guessing a location.
  latitude          DECIMAL(9,6)    NULL,
  longitude         DECIMAL(9,6)    NULL,
  -- Kept separate from the pin (not derived from it) so existing
  -- municipal-level reporting never needs point-in-polygon lookups —
  -- the submitter picks both a pin and a municipality/barangay.
  municipality_code CHAR(1)         NOT NULL,
  barangay_id       INT UNSIGNED    NOT NULL,
  note              VARCHAR(500)    NULL,
  created_at        DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (sighting_id),
  KEY idx_sightings_species (sp_id),
  KEY idx_sightings_date (sighting_date),
  KEY idx_sightings_species_date (sp_id, sighting_date),
  KEY idx_sightings_municipality (municipality_code),
  KEY idx_sightings_map (latitude, longitude, sighting_date),
  CONSTRAINT fk_sightings_species
    FOREIGN KEY (sp_id) REFERENCES species (sp_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_sightings_municipality
    FOREIGN KEY (municipality_code) REFERENCES municipalities (code)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_sightings_barangay
    FOREIGN KEY (barangay_id) REFERENCES barangays (barangay_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_sightings_coordinates
    CHECK (
      (latitude IS NULL AND longitude IS NULL) OR
      (latitude BETWEEN -90 AND 90 AND longitude BETWEEN -180 AND 180)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------
-- Contact form
-- --------------------------------------------------------

CREATE TABLE messages (
  mess_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(255)    NOT NULL,
  email       VARCHAR(255)    NOT NULL,
  message     TEXT            NOT NULL,
  status      ENUM('Unread','Read') NOT NULL DEFAULT 'Unread',
  created_at  TIMESTAMP(6)    NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (mess_id),
  KEY idx_messages_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE replies (
  reply_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  mess_id     BIGINT UNSIGNED NOT NULL,
  reply       TEXT            NOT NULL,
  status      ENUM('Unread','Read') NOT NULL DEFAULT 'Unread',
  created_at  TIMESTAMP(6)    NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (reply_id),
  KEY idx_replies_message (mess_id),
  CONSTRAINT fk_replies_message
    FOREIGN KEY (mess_id) REFERENCES messages (mess_id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------
-- Notifications (unifies `notif` + `notif_user`)
-- --------------------------------------------------------

CREATE TABLE notifications (
  notification_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  -- 'Staff' included so permit-application notifications can route to Staff
  -- (who now own the approve/decline workflow), not just Admin.
  recipient_type   ENUM('Admin','Staff','User') NOT NULL,
  user_id          BIGINT UNSIGNED NULL,   -- set when recipient_type = 'User'
  permit_id        BIGINT UNSIGNED NULL,
  description      VARCHAR(255)    NOT NULL,
  status           ENUM('Pending','Read') NOT NULL DEFAULT 'Pending',
  created_at       DATETIME(6)     NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (notification_id),
  KEY idx_notifications_user (user_id),
  KEY idx_notifications_permit (permit_id),
  KEY idx_notifications_recipient_status (recipient_type, status),
  CONSTRAINT fk_notifications_user
    FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_notifications_permit
    FOREIGN KEY (permit_id) REFERENCES permits (permit_id)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;
