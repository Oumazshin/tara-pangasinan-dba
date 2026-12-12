-- ─────────────────────────────────────────────────────────────────────────────
-- Tara Pangasinan — Schema v2
-- Target  : MariaDB 10.4 (XAMPP). Portable to MySQL 8 per handoff §11.
-- Engine  : InnoDB everywhere (FKs + transactions).
-- Charset : utf8mb4 / utf8mb4_unicode_ci everywhere.
-- Run     : mysql --default-character-set=utf8mb4 -u root -e "source C:/full/path/01_schema.sql"
-- Order   : see docs/DBA/DBA_REDEVELOPMENT_HANDOFF.md §4.3. Views/routines/triggers/security
--           are separate files (06-09) and run after this one and after the seeds.
-- ─────────────────────────────────────────────────────────────────────────────

USE tara_pangasinan;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS login_attempts;
DROP TABLE IF EXISTS audit_log;
DROP TABLE IF EXISTS contact_messages;
DROP TABLE IF EXISTS booking_addons;
DROP TABLE IF EXISTS bookings;
DROP TABLE IF EXISTS promos;
DROP TABLE IF EXISTS addons;
DROP TABLE IF EXISTS time_slots;
DROP TABLE IF EXISTS tour_inclusions;
DROP TABLE IF EXISTS tour_spots;
DROP TABLE IF EXISTS tours;
DROP TABLE IF EXISTS tour_badges;
DROP TABLE IF EXISTS saved_spots;
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS festival_activities;
DROP TABLE IF EXISTS festivals;
DROP TABLE IF EXISTS delicacies;
DROP TABLE IF EXISTS spot_activities;
DROP TABLE IF EXISTS activities;
DROP TABLE IF EXISTS spot_tips;
DROP TABLE IF EXISTS spot_images;
DROP TABLE IF EXISTS spot_fees;
DROP TABLE IF EXISTS tourist_spots;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS municipality_populations;
DROP TABLE IF EXISTS municipalities;
DROP TABLE IF EXISTS districts;
DROP TABLE IF EXISTS provinces;

SET FOREIGN_KEY_CHECKS = 1;

-- ═══════════════════════════════════════════════════════════════════════════
-- GEOGRAPHY: provinces → districts → municipalities
-- ═══════════════════════════════════════════════════════════════════════════

-- provinces.capital_municipality_id is a forward reference to municipalities,
-- which itself references districts → provinces: a circular reference. Create
-- the table without that FK, then ALTER it in after municipalities exists
-- (see bottom of this section). Seed order: province (capital NULL) → districts
-- → municipalities → UPDATE provinces SET capital_municipality_id.
CREATE TABLE provinces (
    province_id             TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name                    VARCHAR(100) NOT NULL,
    region                  VARCHAR(100) NOT NULL,
    capital_municipality_id SMALLINT UNSIGNED NULL,
    description             TEXT NULL,
    CONSTRAINT uq_provinces_name UNIQUE (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE districts (
    district_id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    province_id TINYINT UNSIGNED NOT NULL,
    district_no TINYINT UNSIGNED NOT NULL,
    name        VARCHAR(50) NOT NULL,
    description VARCHAR(500) NULL,
    CONSTRAINT uq_districts_province_no UNIQUE (province_id, district_no),
    CONSTRAINT chk_districts_no CHECK (district_no BETWEEN 1 AND 20),
    CONSTRAINT fk_districts_province FOREIGN KEY (province_id)
        REFERENCES provinces (province_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- No province_id column here: it would be transitive through district_id (3NF).
-- No population column here either: see municipality_populations below.
CREATE TABLE municipalities (
    municipality_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    district_id     TINYINT UNSIGNED NOT NULL,
    name            VARCHAR(100) NOT NULL,
    slug            VARCHAR(80) NOT NULL,
    lgu_type        ENUM('Municipality', 'Component City', 'Independent Component City')
                        NOT NULL DEFAULT 'Municipality',
    tagline         VARCHAR(150) NULL,
    description     TEXT NULL,
    land_area_km2   DECIMAL(8,2) NULL,
    income_class    TINYINT UNSIGNED NULL,
    barangay_count  SMALLINT UNSIGNED NULL,
    zip_code        CHAR(4) NULL,
    lat             DECIMAL(9,6) NULL,
    lng             DECIMAL(9,6) NULL,
    image           VARCHAR(255) NULL,
    created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_municipalities_name UNIQUE (name),
    CONSTRAINT uq_municipalities_slug UNIQUE (slug),
    CONSTRAINT uq_municipalities_zip UNIQUE (zip_code),
    CONSTRAINT chk_municipalities_area CHECK (land_area_km2 IS NULL OR land_area_km2 > 0),
    CONSTRAINT chk_municipalities_income CHECK (income_class IS NULL OR income_class BETWEEN 1 AND 6),
    CONSTRAINT chk_municipalities_lat CHECK (lat IS NULL OR lat BETWEEN 15.0 AND 17.0),
    CONSTRAINT chk_municipalities_lng CHECK (lng IS NULL OR lng BETWEEN 119.5 AND 121.0),
    CONSTRAINT fk_municipalities_district FOREIGN KEY (district_id)
        REFERENCES districts (district_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE provinces
    ADD CONSTRAINT fk_provinces_capital FOREIGN KEY (capital_municipality_id)
        REFERENCES municipalities (municipality_id) ON DELETE SET NULL;

-- Census history: one row per town per census year. A population_2015/2020/2024
-- column layout would be a repeating group (1NF) and need ALTER TABLE every
-- census; this table avoids both. Province totals are SUM()'d, never stored.
CREATE TABLE municipality_populations (
    municipality_id SMALLINT UNSIGNED NOT NULL,
    census_year     SMALLINT UNSIGNED NOT NULL,
    population      INT UNSIGNED NOT NULL,
    source          VARCHAR(100) NOT NULL,
    PRIMARY KEY (municipality_id, census_year),
    CONSTRAINT chk_municipality_populations_year CHECK (census_year BETWEEN 1900 AND 2100),
    CONSTRAINT chk_municipality_populations_value CHECK (population > 0),
    CONSTRAINT fk_municipality_populations_municipality FOREIGN KEY (municipality_id)
        REFERENCES municipalities (municipality_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ═══════════════════════════════════════════════════════════════════════════
-- CATALOG: categories, tourist_spots (+ fees/images/tips/activities),
--          delicacies, festivals (+ activities)
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE categories (
    category_id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    slug        VARCHAR(50) NOT NULL,
    icon        VARCHAR(255) NULL,
    description VARCHAR(300) NULL,
    CONSTRAINT uq_categories_name UNIQUE (name),
    CONSTRAINT uq_categories_slug UNIQUE (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tourist_spots (
    spot_id            SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    municipality_id    SMALLINT UNSIGNED NOT NULL,
    category_id        TINYINT UNSIGNED NOT NULL,
    slug               VARCHAR(80) NOT NULL,
    name               VARCHAR(150) NOT NULL,
    spot_type          VARCHAR(80) NULL,
    short_desc         VARCHAR(300) NOT NULL,
    description        TEXT NOT NULL,
    image              VARCHAR(255) NOT NULL,
    address_line       VARCHAR(200) NULL,
    lat                DECIMAL(9,6) NULL,
    lng                DECIMAL(9,6) NULL,
    is_open_24h        BOOLEAN NOT NULL DEFAULT 0,
    opening_time       TIME NULL,
    closing_time       TIME NULL,
    schedule_note      VARCHAR(150) NULL,
    year_established   SMALLINT UNSIGNED NULL,
    best_time_to_visit VARCHAR(80) NULL,
    contact_phone      VARCHAR(30) NULL,
    website            VARCHAR(255) NULL,
    is_active          BOOLEAN NOT NULL DEFAULT 1,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_tourist_spots_slug UNIQUE (slug),
    CONSTRAINT chk_tourist_spots_lat CHECK (lat IS NULL OR lat BETWEEN 15.0 AND 17.0),
    CONSTRAINT chk_tourist_spots_lng CHECK (lng IS NULL OR lng BETWEEN 119.5 AND 121.0),
    CONSTRAINT chk_tourist_spots_year CHECK (year_established IS NULL OR year_established BETWEEN 1500 AND 2100),
    CONSTRAINT chk_tourist_spots_24h CHECK (is_open_24h = 0 OR (opening_time IS NULL AND closing_time IS NULL)),
    CONSTRAINT chk_tourist_spots_hours CHECK (opening_time IS NULL OR closing_time IS NULL OR closing_time > opening_time),
    CONSTRAINT fk_tourist_spots_municipality FOREIGN KEY (municipality_id)
        REFERENCES municipalities (municipality_id) ON DELETE RESTRICT,
    CONSTRAINT fk_tourist_spots_category FOREIGN KEY (category_id)
        REFERENCES categories (category_id) ON DELETE RESTRICT,
    INDEX idx_tourist_spots_municipality_category (municipality_id, category_id),
    INDEX idx_tourist_spots_category (category_id),
    FULLTEXT INDEX ft_tourist_spots_search (name, short_desc, description)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE spot_fees (
    fee_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    spot_id    SMALLINT UNSIGNED NOT NULL,
    fee_label  VARCHAR(60) NOT NULL,
    amount_min DECIMAL(8,2) NOT NULL,
    amount_max DECIMAL(8,2) NULL,
    note       VARCHAR(150) NULL,
    CONSTRAINT uq_spot_fees_spot_label UNIQUE (spot_id, fee_label),
    CONSTRAINT chk_spot_fees_min CHECK (amount_min >= 0),
    CONSTRAINT chk_spot_fees_max CHECK (amount_max IS NULL OR amount_max >= amount_min),
    CONSTRAINT fk_spot_fees_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE spot_images (
    image_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    spot_id    SMALLINT UNSIGNED NOT NULL,
    image_url  VARCHAR(255) NOT NULL,
    caption    VARCHAR(200) NULL,
    sort_order TINYINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT uq_spot_images_spot_url UNIQUE (spot_id, image_url),
    CONSTRAINT fk_spot_images_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE spot_tips (
    tip_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    spot_id    SMALLINT UNSIGNED NOT NULL,
    tip        VARCHAR(500) NOT NULL,
    sort_order TINYINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT fk_spot_tips_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE activities (
    activity_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(80) NOT NULL,
    slug        VARCHAR(80) NOT NULL,
    CONSTRAINT uq_activities_name UNIQUE (name),
    CONSTRAINT uq_activities_slug UNIQUE (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE spot_activities (
    spot_id     SMALLINT UNSIGNED NOT NULL,
    activity_id SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (spot_id, activity_id),
    CONSTRAINT fk_spot_activities_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE CASCADE,
    CONSTRAINT fk_spot_activities_activity FOREIGN KEY (activity_id)
        REFERENCES activities (activity_id) ON DELETE RESTRICT,
    INDEX idx_spot_activities_activity (activity_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE delicacies (
    delicacy_id     SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    municipality_id SMALLINT UNSIGNED NOT NULL,
    slug            VARCHAR(80) NOT NULL,
    name            VARCHAR(150) NOT NULL,
    delicacy_type   VARCHAR(60) NULL,
    short_desc      VARCHAR(300) NOT NULL,
    description     TEXT NOT NULL,
    image           VARCHAR(255) NOT NULL,
    price_note      VARCHAR(100) NULL,
    where_to_buy    VARCHAR(200) NULL,
    created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_delicacies_slug UNIQUE (slug),
    CONSTRAINT fk_delicacies_municipality FOREIGN KEY (municipality_id)
        REFERENCES municipalities (municipality_id) ON DELETE RESTRICT,
    INDEX idx_delicacies_municipality (municipality_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE festivals (
    festival_id          SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    municipality_id      SMALLINT UNSIGNED NOT NULL,
    featured_delicacy_id SMALLINT UNSIGNED NULL,
    slug                 VARCHAR(80) NOT NULL,
    name                 VARCHAR(150) NOT NULL,
    short_desc           VARCHAR(300) NOT NULL,
    description          TEXT NOT NULL,
    image                VARCHAR(255) NOT NULL,
    month_start          TINYINT UNSIGNED NULL,
    month_end            TINYINT UNSIGNED NULL,
    fixed_day            TINYINT UNSIGNED NULL,
    schedule_note        VARCHAR(150) NULL,
    CONSTRAINT uq_festivals_slug UNIQUE (slug),
    CONSTRAINT chk_festivals_month_start CHECK (month_start IS NULL OR month_start BETWEEN 1 AND 12),
    CONSTRAINT chk_festivals_month_end CHECK (month_end IS NULL OR month_end BETWEEN 1 AND 12),
    CONSTRAINT chk_festivals_fixed_day CHECK (fixed_day IS NULL OR fixed_day BETWEEN 1 AND 31),
    CONSTRAINT chk_festivals_month_order CHECK (month_end IS NULL OR month_start IS NOT NULL),
    CONSTRAINT fk_festivals_municipality FOREIGN KEY (municipality_id)
        REFERENCES municipalities (municipality_id) ON DELETE RESTRICT,
    CONSTRAINT fk_festivals_delicacy FOREIGN KEY (featured_delicacy_id)
        REFERENCES delicacies (delicacy_id) ON DELETE SET NULL,
    INDEX idx_festivals_municipality (municipality_id),
    INDEX idx_festivals_month (month_start)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE festival_activities (
    festival_id SMALLINT UNSIGNED NOT NULL,
    activity_id SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (festival_id, activity_id),
    CONSTRAINT fk_festival_activities_festival FOREIGN KEY (festival_id)
        REFERENCES festivals (festival_id) ON DELETE CASCADE,
    CONSTRAINT fk_festival_activities_activity FOREIGN KEY (activity_id)
        REFERENCES activities (activity_id) ON DELETE RESTRICT,
    INDEX idx_festival_activities_activity (activity_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ═══════════════════════════════════════════════════════════════════════════
-- USERS & ENGAGEMENT
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE users (
    user_id       INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    email         VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name    VARCHAR(100) NOT NULL,
    last_name     VARCHAR(100) NOT NULL,
    phone         VARCHAR(30) NULL,
    city          VARCHAR(150) NULL,
    bio           TEXT NULL,
    avatar_url    VARCHAR(255) NULL,
    is_active     BOOLEAN NOT NULL DEFAULT 1,
    last_login_at DATETIME NULL,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    -- UNIQUE already creates an index; no separate idx_email (v1 finding #15).
    CONSTRAINT uq_users_email UNIQUE (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE reviews (
    review_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id    INT UNSIGNED NOT NULL,
    spot_id    SMALLINT UNSIGNED NOT NULL,
    rating     TINYINT UNSIGNED NOT NULL,
    body       TEXT NOT NULL,
    photo_url  VARCHAR(255) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NULL,
    CONSTRAINT uq_reviews_user_spot UNIQUE (user_id, spot_id),
    CONSTRAINT chk_reviews_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT chk_reviews_body_length CHECK (CHAR_LENGTH(body) BETWEEN 10 AND 1000),
    CONSTRAINT fk_reviews_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_reviews_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE CASCADE,
    INDEX idx_reviews_spot_created (spot_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE saved_spots (
    user_id  INT UNSIGNED NOT NULL,
    spot_id  SMALLINT UNSIGNED NOT NULL,
    saved_at DATETIME NOT NULL,
    PRIMARY KEY (user_id, spot_id),
    CONSTRAINT fk_saved_spots_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE CASCADE,
    CONSTRAINT fk_saved_spots_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE CASCADE,
    -- Serves "most saved spots" queries without a full scan.
    INDEX idx_saved_spots_spot (spot_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ═══════════════════════════════════════════════════════════════════════════
-- TOURS & BOOKINGS
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE tour_badges (
    badge_id  TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    label     VARCHAR(40) NOT NULL,
    color_hex CHAR(7) NOT NULL,
    CONSTRAINT uq_tour_badges_label UNIQUE (label),
    CONSTRAINT chk_tour_badges_color CHECK (color_hex REGEXP '^#[0-9A-Fa-f]{6}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tours (
    tour_id             SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    municipality_id     SMALLINT UNSIGNED NOT NULL,
    badge_id            TINYINT UNSIGNED NULL,
    slug                VARCHAR(80) NOT NULL,
    name                VARCHAR(200) NOT NULL,
    duration_hours_min  DECIMAL(3,1) NOT NULL,
    duration_hours_max  DECIMAL(3,1) NULL,
    price_per_guest     DECIMAL(10,2) NOT NULL,
    max_guests_per_slot SMALLINT UNSIGNED NOT NULL DEFAULT 30,
    image               VARCHAR(255) NOT NULL,
    meeting_point       VARCHAR(200) NOT NULL,
    is_active           BOOLEAN NOT NULL DEFAULT 1,
    created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_tours_slug UNIQUE (slug),
    CONSTRAINT chk_tours_duration_min CHECK (duration_hours_min > 0),
    CONSTRAINT chk_tours_duration_max CHECK (duration_hours_max IS NULL OR duration_hours_max >= duration_hours_min),
    CONSTRAINT chk_tours_price CHECK (price_per_guest >= 0),
    CONSTRAINT chk_tours_max_guests CHECK (max_guests_per_slot > 0),
    CONSTRAINT fk_tours_municipality FOREIGN KEY (municipality_id)
        REFERENCES municipalities (municipality_id) ON DELETE RESTRICT,
    CONSTRAINT fk_tours_badge FOREIGN KEY (badge_id)
        REFERENCES tour_badges (badge_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tour_spots (
    tour_id    SMALLINT UNSIGNED NOT NULL,
    spot_id    SMALLINT UNSIGNED NOT NULL,
    stop_order TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (tour_id, spot_id),
    CONSTRAINT uq_tour_spots_order UNIQUE (tour_id, stop_order),
    CONSTRAINT fk_tour_spots_tour FOREIGN KEY (tour_id)
        REFERENCES tours (tour_id) ON DELETE CASCADE,
    CONSTRAINT fk_tour_spots_spot FOREIGN KEY (spot_id)
        REFERENCES tourist_spots (spot_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE tour_inclusions (
    inclusion_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tour_id      SMALLINT UNSIGNED NOT NULL,
    item         VARCHAR(150) NOT NULL,
    sort_order   TINYINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT uq_tour_inclusions_tour_item UNIQUE (tour_id, item),
    CONSTRAINT fk_tour_inclusions_tour FOREIGN KEY (tour_id)
        REFERENCES tours (tour_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE time_slots (
    slot_id    TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    start_time TIME NOT NULL,
    label      VARCHAR(40) NOT NULL,
    icon       VARCHAR(8) NULL,
    CONSTRAINT uq_time_slots_start UNIQUE (start_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE addons (
    addon_id    TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    code        VARCHAR(40) NOT NULL,
    name        VARCHAR(150) NOT NULL,
    description VARCHAR(500) NOT NULL,
    price       DECIMAL(10,2) NOT NULL,
    is_active   BOOLEAN NOT NULL DEFAULT 1,
    CONSTRAINT uq_addons_code UNIQUE (code),
    CONSTRAINT chk_addons_price CHECK (price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Natural primary key on purpose: immutable and user-typed, unlike every other
-- entity here (handoff §4.2).
CREATE TABLE promos (
    code          VARCHAR(40) PRIMARY KEY,
    discount_type ENUM('percent', 'fixed') NOT NULL,
    value         DECIMAL(10,2) NOT NULL,
    label         VARCHAR(120) NOT NULL,
    is_active     BOOLEAN NOT NULL DEFAULT 1,
    starts_at     DATETIME NULL,
    expires_at    DATETIME NULL,
    CONSTRAINT chk_promos_value CHECK (value > 0),
    CONSTRAINT chk_promos_percent_bound CHECK (discount_type = 'fixed' OR value <= 100),
    CONSTRAINT chk_promos_dates CHECK (starts_at IS NULL OR expires_at IS NULL OR expires_at > starts_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- unit_price/discount/total/contact_* are deliberate snapshots of facts at
-- booking time, not a 3NF violation — see docs/DBA/01-NORMALIZATION.md §2.
-- "tour_date must be in the future" is enforced by a trigger, not a CHECK,
-- because CURDATE() is non-deterministic (handoff §4.8, §11).
CREATE TABLE bookings (
    booking_id       INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    reference        CHAR(10) NOT NULL,
    user_id          INT UNSIGNED NULL,
    tour_id          SMALLINT UNSIGNED NOT NULL,
    slot_id          TINYINT UNSIGNED NOT NULL,
    tour_date        DATE NOT NULL,
    adults           TINYINT UNSIGNED NOT NULL,
    children         TINYINT UNSIGNED NOT NULL DEFAULT 0,
    infants          TINYINT UNSIGNED NOT NULL DEFAULT 0,
    unit_price       DECIMAL(10,2) NOT NULL,
    promo_code       VARCHAR(40) NULL,
    discount         DECIMAL(10,2) NOT NULL DEFAULT 0,
    total            DECIMAL(10,2) NOT NULL,
    status           ENUM('upcoming', 'completed', 'cancelled') NOT NULL DEFAULT 'upcoming',
    contact_name     VARCHAR(150) NOT NULL,
    contact_email    VARCHAR(255) NOT NULL,
    contact_phone    VARCHAR(30) NOT NULL,
    special_requests TEXT NULL,
    booked_at        DATETIME NOT NULL,
    cancelled_at     DATETIME NULL,
    CONSTRAINT uq_bookings_reference UNIQUE (reference),
    CONSTRAINT chk_bookings_adults CHECK (adults BETWEEN 1 AND 20),
    CONSTRAINT chk_bookings_children CHECK (children <= 20),
    CONSTRAINT chk_bookings_infants CHECK (infants <= 20),
    CONSTRAINT chk_bookings_unit_price CHECK (unit_price >= 0),
    CONSTRAINT chk_bookings_discount CHECK (discount >= 0),
    CONSTRAINT chk_bookings_total CHECK (total >= 0),
    CONSTRAINT chk_bookings_cancelled_at CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CONSTRAINT fk_bookings_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE SET NULL,
    CONSTRAINT fk_bookings_tour FOREIGN KEY (tour_id)
        REFERENCES tours (tour_id) ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_slot FOREIGN KEY (slot_id)
        REFERENCES time_slots (slot_id) ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_promo FOREIGN KEY (promo_code)
        REFERENCES promos (code) ON DELETE SET NULL,
    INDEX idx_bookings_user_status (user_id, status),
    INDEX idx_bookings_tour_date_slot (tour_id, tour_date, slot_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE booking_addons (
    booking_id    INT UNSIGNED NOT NULL,
    addon_id      TINYINT UNSIGNED NOT NULL,
    price_charged DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (booking_id, addon_id),
    CONSTRAINT chk_booking_addons_price CHECK (price_charged >= 0),
    CONSTRAINT fk_booking_addons_booking FOREIGN KEY (booking_id)
        REFERENCES bookings (booking_id) ON DELETE CASCADE,
    CONSTRAINT fk_booking_addons_addon FOREIGN KEY (addon_id)
        REFERENCES addons (addon_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ═══════════════════════════════════════════════════════════════════════════
-- OTHER: contact, audit, (optional) login throttling
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE contact_messages (
    message_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id      INT UNSIGNED NULL,
    first_name   VARCHAR(100) NOT NULL,
    last_name    VARCHAR(100) NOT NULL,
    email        VARCHAR(255) NOT NULL,
    subject      VARCHAR(80) NOT NULL,
    message      TEXT NOT NULL,
    ip_address   VARCHAR(45) NULL,
    is_read      BOOLEAN NOT NULL DEFAULT 0,
    submitted_at DATETIME NOT NULL,
    CONSTRAINT fk_contact_messages_user FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE SET NULL,
    INDEX idx_contact_messages_submitted (submitted_at),
    INDEX idx_contact_messages_ip_submitted (ip_address, submitted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- app_user_id has NO FK on purpose: the audit trail must survive the deletion
-- of the user it names (handoff §4.3). db_user is set by the audit triggers
-- (08_triggers.sql) from USER(), the connected DB account (CURRENT_USER()
-- would return the trigger's DEFINER), independent of the app-level app_user_id.
CREATE TABLE audit_log (
    audit_id    BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    table_name  VARCHAR(64) NOT NULL,
    record_id   VARCHAR(64) NOT NULL,
    action      ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    app_user_id INT UNSIGNED NULL,
    db_user     VARCHAR(100) NOT NULL,
    old_values  LONGTEXT NULL,
    new_values  LONGTEXT NULL,
    changed_at  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT chk_audit_log_old_json CHECK (old_values IS NULL OR JSON_VALID(old_values)),
    CONSTRAINT chk_audit_log_new_json CHECK (new_values IS NULL OR JSON_VALID(new_values)),
    INDEX idx_audit_log_table_record (table_name, record_id),
    INDEX idx_audit_log_changed_at (changed_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Should-level (handoff §4.3): supports login throttling (max N failed
-- attempts per email per window), the same pattern as the contact-form
-- rate limit that already exists in the app.
CREATE TABLE login_attempts (
    attempt_id   BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    email        VARCHAR(255) NOT NULL,
    ip_address   VARCHAR(45) NOT NULL,
    succeeded    BOOLEAN NOT NULL,
    attempted_at DATETIME NOT NULL,
    INDEX idx_login_attempts_email (email, attempted_at),
    INDEX idx_login_attempts_ip (ip_address, attempted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
