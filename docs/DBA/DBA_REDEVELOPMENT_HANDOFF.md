# Tara Pangasinan — DBA Redevelopment Handoff

> **What this is:** the implementation plan for turning the Web Dev project *Tara Pangasinan* into the **Database Administration (DBA)** project, based on the instructor's consultation comments.
> **Who reads it:** a fresh Claude Code chat (or a groupmate) that will do the actual implementation, phase by phase.
> **Written:** 2026-12-09, from a full read of `sql/`, `api/`, `includes/`, `data/spots.json` and the consultation PDF.

---

## 0. Kickoff prompt (paste this into a new Claude Code session opened in the project folder)

```text
@docs/DBA/DBA_REDEVELOPMENT_HANDOFF.md
@docs/DBA/data/README.md

We're redeveloping this tourism web app for our Database Administration (DBA) subject.
The attached handoff is the full plan and the source of truth; read it completely first.
CLAUDE.md has the project conventions; where it and the handoff disagree, the handoff wins.

Goal for this session: Phases 0–3, plus the first ~10 queries of Phase 6, for our progress check.
- Phase 0: create branch dba/v2-database, move the v1 SQL into sql/legacy/, add .gitignore,
  config/database.example.php and the .htaccess denies.
- Phase 1: write docs/DBA/01-NORMALIZATION.md (v1 audit + the UNF→1NF→2NF→3NF walk in section 13).
- Phase 2: sql/00_database.sql and sql/01_schema.sql exactly per section 4.3 (29 tables).
- Phase 3: seeds 02–05. Generate the geography seeds from the CSVs in docs/DBA/data/,
  and the catalog seed from data/spots.json. Don't reuse the old sql/seed-spots*.sql files
  and don't invent any figures.

Environment:
- Database is the XAMPP MariaDB 10.4 server: use C:\xampp\mysql\bin\mysql.exe with
  --default-character-set=utf8mb4. The mysql on PATH may be a MySQL 8 client; don't use it.
- If you can't connect, tell me and I'll start MySQL in XAMPP.
- Never pipe .sql files through PowerShell (it breaks ₱ and –); use mysql -e "source <abs path>".

Rules:
- Use the defaults in handoff section 12 unless I say otherwise.
- Don't touch the frontend (HTML/CSS/JS) or the API yet.
- After each phase, run its acceptance checks from section 9, show me the results, then commit.
- Commit messages must not include a Claude co-author line. Ask me before pushing.
- Expected query results must be real output from running the query, never typed by hand.
```

Later sessions: attach the handoff again and ask for Phases 4–6, then 7–8, then 9.

---

## 1. Context

### 1.1 Project
- **Tara Pangasinan** is a tourism web app for Pangasinan Province. It started as the COMP-20163 Web Development final project (PUP CCIS, BSCS).
- It now has to be **adapted for the DBA subject**: integrate DBA fundamentals (normalization, constraints, queries/CRUD, security, etc.) into the existing app.
- Stack: vanilla HTML/CSS/JS frontend, native PHP 8 + PDO API under `api/`, MariaDB 10.4 (XAMPP). DB name `tara_pangasinan`.

### 1.2 Current state of the repo (as of this handoff)
- Repository: **https://github.com/shousrn/tara-pangasinan-dba** (`main`). `README.md` and `CLAUDE.md` describe the DBA project. The Web Development deliverables are archived in `docs/webdev/`.
- v1 schema: `sql/schema.sql` has 14 tables. Seeds: `seed-lookups.sql`, `seed-spots.sql`, `seed-demo.sql`.
- **`sql/seed-spots.sql` is UTF-16** (it was made with a PowerShell `>` redirect). A converted copy (`seed-spots-utf8.sql`) on the original machine has a BOM and mojibake (`₱` became `Γé▒`, `–` became `ΓÇô`); it is deliberately **not committed**. **Don't reuse either.** The clean source of truth for catalog content is **`data/spots.json`** (valid UTF-8, 25 records).
- The XAMPP MySQL service was **not running** when this was checked. Start it from the XAMPP Control Panel first.
- Two MySQL clients exist on this machine: **MySQL 8.0** (on PATH) and **XAMPP MariaDB 10.4** (`C:\xampp\mysql\bin\`). The app's data lives in the XAMPP server. Use XAMPP's `mysql.exe`/`mysqldump.exe`. Mixing in the MySQL 8 `mysqldump` against MariaDB causes errors.

### 1.3 Hard constraints carried over from Web Dev (keep them)
- No frameworks (no React/Vue/Tailwind/Bootstrap/Laravel), no build step, no package managers.
- API uses only GET/POST. Every mutation is POST.
- **PDO prepared statements only.** No user input concatenated into SQL. Keep `ATTR_EMULATE_PREPARES => false`.
- Use only `password_hash()`/`password_verify()` for passwords.
- Keep the **slug-based API contract** (`details.html?id=hundred-islands`, `spot_id: "hundred-islands"`). The DB can switch to integer keys internally (Section 4.2), but the API translates slugs at the boundary so the frontend barely changes.

---

## 2. What the instructor asked for (consultation summary)

Translated from the consultation notes and the index card (*"Web App — BSCS 4-3 — w/ Municipalities → Tourist Spots"*):

| # | Instructor comment | What it means for us |
|---|---|---|
| 1 | The website is okay. | Keep the app. No visual redesign needed. |
| 2 | Make sure it has **proper normalization, 1NF to 3NF**. Add tables/entities if any are missing. | Run a normalization audit on v1 and rebuild it as v2 in 3NF. Document the UNF→1NF→2NF→3NF walk. |
| 3 | Make sure it can handle **different queries, especially CRUD**. | Write a query pack: CRUD for every main entity, plus joins, aggregates, subqueries, views. |
| 4 | **Start from the general, not tourist spots right away.** Show the list of municipalities/cities first, maybe districts and other info for each part of Pangasinan, and then the tourist spots, delicacies, activities, etc. for each. Location should be specified. | New geographic hierarchy: **Province → District → Municipality/City → (Tourist Spots, Delicacies, Festivals, Activities)**. Every content row gets a location FK. |
| 5 | We decide what else to add. | Extras in this plan: festivals as their own entity, fees, schedules, audit log, and more. |
| 6 | Visuals don't matter much. **What matters is that the database works and is capable.** | Put the effort into the DB layer. Frontend changes stay minimal (two new pages + small edits). |
| 7 | **Progress check next week.** | Section 9 says what to have ready for it. |
| 8 | **Better if queries are ready with their expected results.** | `docs/DBA/03-QUERY-PACK.md` holds every query plus its real output, captured from the seeded DB. |
| 9 | **No admin screen needed.** Showing it in the DBMS (phpMyAdmin) is fine. | Catalog CRUD (municipalities, spots, …) is done in phpMyAdmin with a DB **admin role** and in SQL scripts, not in a new UI. |
| 10 | **ERD not required.** | Optional: a Mermaid diagram in the docs (cheap). Not a priority. |
| 11 | **Security: better if there is some.** | DB accounts with least privilege (roles/GRANT), audit triggers, CHECK/FK defense in depth, locked-down `sql/` and `config/`. |
| 12 | Presentation comes after the Thesis Defense. | No rush on slides. Get the DB right first. |

---

## 3. Audit of the current (v1) database — problems found

Each finding is a concrete talking point for the normalization part of the presentation. Evidence comes from the real files.

| # | Where in v1 | Problem | Concept | v2 fix |
|---|---|---|---|---|
| 1 | `tours.includes` = `'["Local boat crew","Life vest",…]'` | Several values stored in one column (a JSON array) | **1NF** (multivalued attribute) | `tour_inclusions` child table |
| 2 | `spots.entrance` = `"₱200 Adults / ₱100 Children"`, `"₱30 – ₱50 per person"` | Several prices/ranges in one text cell; can't ask "free spots" or "cheapest" | **1NF** (atomicity) | `spot_fees(fee_label, amount_min, amount_max)` |
| 3 | `spots.hours` = `"Open Daily 7AM – 5PM"`, `"Open 24 hours"` | A time range stored as text; can't ask "open at 6 AM" | **1NF** (atomicity) | `opening_time TIME`, `closing_time TIME`, `is_open_24h`, `schedule_note` |
| 4 | `tours.duration` = `"6–8 hours"` | A range stored as text | **1NF** | `duration_hours_min`, `duration_hours_max` |
| 5 | `spots.location` free text: `"Alaminos City"` (hundred-islands) vs `"Alaminos"` (longganisa); `"Ilocos Norte (Nearby)"` | Same place spelled two ways; no master list of places; the location concept is missing | **Update anomaly**, missing entity | `provinces` → `districts` → `municipalities`, with FKs |
| 6 | `tours.location` repeats the spot's town | Redundant copy of a fact stored elsewhere | **Redundancy / 3NF** | `tours.municipality_id` FK + `tour_spots` junction |
| 7 | `tours.badge` → `tours.badge_color` (`'Beach'` → `#0284c7` on every beach tour) | A non-key attribute depends on another non-key attribute | **3NF (transitive dependency)** | `tour_badges(label, color_hex)` |
| 8 | `spots.category ENUM('Nature','Beach','Historical','Festival','Food')` | Can't hold category attributes (icon, description); adding one requires `ALTER TABLE` | Lookup-table design | `categories` table |
| 9 | `spot_activities.activity` free text (`'Swimming'` ×6, `'Photography'` ×6, `'Food Tasting'` ×5) | The same fact typed many times; typos create "new" activities | Redundancy → **M:N** | `activities` + `spot_activities(spot_id, activity_id)` + `festival_activities` |
| 10 | `spot_stats(label, value)`: every spot has a `'Location'` row, some have `'Rating'`/`'Type'` | EAV pattern duplicating real columns; untyped values | EAV anti-pattern, redundancy | Real columns: `spot_type`, `year_established`, `best_time_to_visit`. Drop derivable rows; the API synthesizes the `stats` array |
| 11 | `spots.rating`/`reviews_count`: hundred-islands says **4,948 reviews** but `reviews` has 3 rows for it | Stored derived data has drifted from its source | **Derived attribute / consistency** | Compute in view `v_spot_cards` (AVG/COUNT). Remove the columns |
| 12 | `tours.rating`/`reviews_count` | Fake numbers; no tour-review table exists | Derived data without a source | Drop. If the UI needs a rating, derive it from the visited spots' reviews (`v_tour_cards`) |
| 13 | Food (5) and Festival (5) rows live in `spots` | Different entity types forced into one table: festivals have months, food has no hours/fees | **Entity identification** | `delicacies` and `festivals` tables, each linked to a municipality |
| 14 | `bookings.tour_time VARCHAR` checked against a PHP array `['6:00 AM','8:00 AM','1:00 PM']` | Domain enforced only by app code | Domain integrity | `time_slots` table + FK `bookings.slot_id` |
| 15 | `users`: `email UNIQUE` **and** `INDEX idx_email(email)` | Duplicate index (UNIQUE already creates one) | Index tuning | Drop `idx_email` |
| 16 | Only one CHECK exists (`reviews.rating`) | Weak domain integrity: negative prices, 0 adults, bad coordinates all allowed | Constraints | CHECKs listed in Section 4.3 |
| 17 | `cape-bojeador` has lat 18.508 (Ilocos Norte, outside Pangasinan) | Nothing validates coordinates | Domain integrity | CHECK coordinate bounds. Remove the spot (Section 12) |
| 18 | `seed-spots.sql` is UTF-16; `seed-spots-utf8.sql` has mojibake | Charset corruption from PowerShell redirection | Charset/collation, backup hygiene | Rebuild seeds from `data/spots.json`; take backups with `--result-file` |
| 19 | App connects as `root` with an empty password (`config/database.php`) | No least privilege | **Security** | `tara_app` account with minimal grants (Section 4.9) |
| 20 | `sql/` (demo password hashes) and `config/` are servable by Apache | Data exposure | Security | `.htaccess` `Require all denied` in sensitive folders |
| 21 | `config/database.php` is committed, although its header says it's git-ignored (no `.gitignore` exists) | Credentials in version control | Security | `.gitignore` + `config/database.example.php` |
| 22 | No record of who changed what | No accountability | Auditing | `audit_log` + triggers |
| 23 | Seeds use `NOW()` / `DATE_SUB(NOW(), …)` | Query results change every day, so "expected results" can't be fixed | Reproducibility | Fixed timestamps in every seed |
| 24 | `.htaccess` sends `Access-Control-Allow-Origin: *` | Unneeded for a same-origin app | Security hygiene | Remove the CORS block |

**2NF check (say this explicitly in the doc):** 2NF only matters for tables with composite keys. v1 has two: `saved_spots(user_id, spot_id, saved_at)` and `booking_addons(booking_id, addon_id, price_charged)`. In both, the non-key column depends on the **whole** key, so v1 was already in 2NF. To illustrate a 2NF violation in the presentation, use the hypothetical `booking_addons(booking_id, addon_id, addon_name, price_charged)`: `addon_name` depends only on `addon_id`, a partial dependency.

---

## 4. Target design (v2)

### 4.1 The hierarchy (general → specific)

```
provinces (Pangasinan)
  └── districts (1st … 6th legislative districts)
        └── municipalities (44 municipalities + 4 cities)
              ├── municipality_populations (census history: 2015, 2020, 2024)
              ├── tourist_spots ──┬── spot_fees
              │                   ├── spot_images
              │                   ├── spot_tips
              │                   ├── spot_activities ── activities
              │                   ├── reviews ── users
              │                   └── saved_spots ── users
              ├── delicacies
              ├── festivals ──┬── festival_activities ── activities
              │               └── (featured_delicacy_id → delicacies)
              └── tours ──┬── tour_spots ── tourist_spots
                          ├── tour_inclusions
                          ├── (badge_id → tour_badges)
                          └── bookings ──┬── booking_addons ── addons
                                         ├── (slot_id → time_slots)
                                         ├── (promo_code → promos)
                                         └── (user_id → users)
contact_messages, audit_log, login_attempts (stand-alone)
```

**"Activities per municipality"** (one of the instructor's examples) is a **query/view**, not a table: the union of a town's spot activities and festival activities (`v_municipality_activities`).

### 4.2 Key design decisions (defaults — change only if the user says so)

| Decision | Default | Why / talking point |
|---|---|---|
| Primary keys | **Integer surrogate keys** (`spot_id SMALLINT UNSIGNED AUTO_INCREMENT`) + `slug UNIQUE` as a **candidate key** | Shows surrogate vs natural vs candidate keys. Smaller FKs. The slug can change without cascading updates. |
| Exception | `promos.code` stays a **natural PK** | Immutable and user-typed: a good example of when a natural key is fine. |
| Key naming | `<entity>_id` everywhere (`user_id`, `spot_id`, `municipality_id`) | JOINs read clearly and `USING(...)` becomes possible. PHP queries get rewritten anyway. |
| Food & festivals | **Separate tables** `delicacies`, `festivals` | Matches the instructor's wording ("tourist spots, delicacies, activities"). Alternative considered: a supertype/subtype `attractions` table; rejected as harder to explain and query. Good Q&A material. |
| Reviews & saves | **Tourist spots only** | Avoids a *polymorphic association* (one `item_id` pointing at three tables), which no FK can enforce. Re-point the two demo reviews on food items to real spots. |
| Ratings | **Computed in views**, not stored | Pure 3NF. v1's stored counts had already drifted (finding #11). |
| Population | **Own table** `municipality_populations` (one row per census) | One value per census year is a repeating group. A child table keeps 1NF, needs no `ALTER TABLE` for the next census, and enables growth queries with `LAG()`. Province totals are derived with `SUM()`, never stored. |
| Snapshot columns in `bookings` (`unit_price`, `discount`, `total`, `contact_*`) and `booking_addons.price_charged` | **Keep**, and document them | They record a historical fact at booking time. If the tour price changes later, the booking must not change. This is **not** a 3NF violation, because today's tour price doesn't determine the booking's price. Panels often ask about this. |
| Status values | `bookings.status` stays an **ENUM** | Rule of thumb to present: use a **lookup table** when the value has attributes of its own or users add values (categories, badges, activities); use an **ENUM** for a fixed state machine with no attributes. |
| Barangays | **Not modeled** (free-text `address_line` instead) | Storing both `barangay_id` and `municipality_id` on a spot would create a **transitive dependency** (spot → barangay → municipality). This is a 3NF point worth saying out loud. Possible future extension. |
| Catalog management | phpMyAdmin with the `tara_admin` account + SQL scripts | The instructor said no admin screen is needed. |

### 4.3 Table specifications

Pseudo-DDL. Target **MariaDB 10.4**, `ENGINE=InnoDB`, `DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci` on every table. Give every constraint and index an explicit name (`chk_spots_coords`, `fk_spots_municipality`) so error messages and the demo read well. Verify every statement actually runs on 10.4.

#### Geography
```
provinces
  province_id              TINYINT UNSIGNED PK AI
  name                     VARCHAR(100) NOT NULL UNIQUE          -- 'Pangasinan'
  region                   VARCHAR(100) NOT NULL                 -- 'Region I (Ilocos Region)'
  capital_municipality_id  SMALLINT UNSIGNED NULL  FK→municipalities ON DELETE SET NULL
  description              TEXT NULL
  -- Circular reference (province→capital municipality→district→province):
  -- insert the province with NULL capital, seed municipalities, then UPDATE. Explain this in the demo.

districts
  district_id   TINYINT UNSIGNED PK AI
  province_id   TINYINT UNSIGNED NOT NULL  FK→provinces ON DELETE RESTRICT
  district_no   TINYINT UNSIGNED NOT NULL  CHECK (district_no BETWEEN 1 AND 20)
  name          VARCHAR(50) NOT NULL                    -- '1st District'
  description   VARCHAR(500) NULL                       -- e.g. "Western coastal towns along the West Philippine Sea"
  UNIQUE (province_id, district_no)

municipalities
  municipality_id  SMALLINT UNSIGNED PK AI
  district_id      TINYINT UNSIGNED NOT NULL  FK→districts ON DELETE RESTRICT
  name             VARCHAR(100) NOT NULL UNIQUE
  slug             VARCHAR(80)  NOT NULL UNIQUE
  lgu_type         ENUM('Municipality','Component City','Independent Component City') NOT NULL DEFAULT 'Municipality'
  tagline          VARCHAR(150) NULL
  description      TEXT NULL
  land_area_km2    DECIMAL(8,2) NULL       CHECK (land_area_km2 IS NULL OR land_area_km2 > 0)
  income_class     TINYINT UNSIGNED NULL   CHECK (income_class IS NULL OR income_class BETWEEN 1 AND 6)
  barangay_count   SMALLINT UNSIGNED NULL
  zip_code         CHAR(4) NULL UNIQUE     -- the dataset has 48 distinct codes, 2400–2447
  lat, lng         DECIMAL(9,6) NULL       -- town center, for the map
  image            VARCHAR(255) NULL
  created_at, updated_at  DATETIME (DEFAULT CURRENT_TIMESTAMP / ON UPDATE)
  CHECK (lat IS NULL OR lat BETWEEN 15.0 AND 17.0)
  CHECK (lng IS NULL OR lng BETWEEN 119.5 AND 121.0)
  -- No province_id column here: it would be transitive through district (3NF).
  -- No population column here either: see municipality_populations.

municipality_populations          -- census history, one row per town per census
  municipality_id  SMALLINT UNSIGNED NOT NULL  FK→municipalities ON DELETE CASCADE
  census_year      SMALLINT UNSIGNED NOT NULL  CHECK (census_year BETWEEN 1900 AND 2100)
  population       INT UNSIGNED NOT NULL       CHECK (population > 0)
  source           VARCHAR(100) NOT NULL
  PRIMARY KEY (municipality_id, census_year)
  -- Why a table: columns like population_2015/2020/2024 would be a repeating group (1NF)
  -- and need ALTER TABLE every census. Seeded with 2015, 2020 and 2024 = 144 rows.
```

#### Catalog
```
categories
  category_id TINYINT UNSIGNED PK AI, name VARCHAR(50) UNIQUE, slug UNIQUE, icon VARCHAR(255), description VARCHAR(300) NULL
  -- seed: Nature, Beach, Historical, Religious (Religious is needed for the many church/shrine candidates in docs/DBA/data)

tourist_spots
  spot_id            SMALLINT UNSIGNED PK AI
  municipality_id    SMALLINT UNSIGNED NOT NULL  FK→municipalities ON DELETE RESTRICT
  category_id        TINYINT UNSIGNED  NOT NULL  FK→categories     ON DELETE RESTRICT
  slug               VARCHAR(80) NOT NULL UNIQUE
  name               VARCHAR(150) NOT NULL
  spot_type          VARCHAR(80) NULL           -- 'Golden Sand Beach', 'Cave Pool' (was a spot_stats 'Type' row)
  short_desc         VARCHAR(300) NOT NULL
  description        TEXT NOT NULL
  image              VARCHAR(255) NOT NULL
  address_line       VARCHAR(200) NULL          -- barangay / landmark text
  lat, lng           DECIMAL(9,6) NULL          -- same bounds CHECK as municipalities
  is_open_24h        BOOLEAN NOT NULL DEFAULT 0
  opening_time       TIME NULL
  closing_time       TIME NULL
  schedule_note      VARCHAR(150) NULL          -- 'Seasonal (check schedule)', 'Grounds always open'
  year_established   SMALLINT UNSIGNED NULL     CHECK (year_established IS NULL OR year_established BETWEEN 1500 AND 2100)
  best_time_to_visit VARCHAR(80) NULL
  contact_phone      VARCHAR(30) NULL
  website            VARCHAR(255) NULL
  is_active          BOOLEAN NOT NULL DEFAULT 1   -- soft delete / hide
  created_at, updated_at
  CHECK (is_open_24h = 0 OR (opening_time IS NULL AND closing_time IS NULL))
  CHECK (opening_time IS NULL OR closing_time IS NULL OR closing_time > opening_time)
  INDEX (municipality_id, category_id), INDEX (category_id)
  FULLTEXT (name, short_desc, description)

spot_fees
  fee_id INT UNSIGNED PK AI
  spot_id     FK→tourist_spots ON DELETE CASCADE
  fee_label   VARCHAR(60) NOT NULL         -- 'Adult', 'Child', 'Per person', 'Lighthouse climb', 'Entrance'
  amount_min  DECIMAL(8,2) NOT NULL  CHECK (amount_min >= 0)   -- 0 = free
  amount_max  DECIMAL(8,2) NULL      CHECK (amount_max IS NULL OR amount_max >= amount_min)
  note        VARCHAR(150) NULL        -- 'Resort fees vary'
  UNIQUE (spot_id, fee_label)

spot_images  (image_id PK, spot_id FK CASCADE, image_url VARCHAR(255) NOT NULL, caption NULL, sort_order TINYINT UNSIGNED, UNIQUE(spot_id, image_url))
spot_tips    (tip_id PK, spot_id FK CASCADE, tip VARCHAR(500) NOT NULL, sort_order TINYINT UNSIGNED)

activities           (activity_id SMALLINT PK AI, name VARCHAR(80) UNIQUE, slug UNIQUE)
spot_activities      (spot_id FK CASCADE, activity_id FK RESTRICT, PRIMARY KEY (spot_id, activity_id), INDEX(activity_id))
festival_activities  (festival_id FK CASCADE, activity_id FK RESTRICT, PRIMARY KEY (festival_id, activity_id), INDEX(activity_id))

delicacies
  delicacy_id      SMALLINT UNSIGNED PK AI
  municipality_id  FK→municipalities ON DELETE RESTRICT     -- place of origin / most known for
  slug UNIQUE, name VARCHAR(150) NOT NULL
  delicacy_type    VARCHAR(60) NULL     -- 'Rice Cake', 'Street Food', 'Seafood'
  short_desc VARCHAR(300) NOT NULL, description TEXT NOT NULL, image VARCHAR(255) NOT NULL
  price_note       VARCHAR(100) NULL    -- 'Prices vary'
  where_to_buy     VARCHAR(200) NULL    -- 'Galvan Street night stalls, 5PM–2AM'
  created_at, updated_at
  INDEX (municipality_id)

festivals
  festival_id           SMALLINT UNSIGNED PK AI
  municipality_id       FK→municipalities ON DELETE RESTRICT
  featured_delicacy_id  SMALLINT UNSIGNED NULL FK→delicacies ON DELETE SET NULL   -- Bangus Festival → Dagupan Bangus
  slug UNIQUE, name VARCHAR(150) NOT NULL
  short_desc, description, image
  month_start   TINYINT UNSIGNED NULL  CHECK (month_start IS NULL OR month_start BETWEEN 1 AND 12)
  month_end     TINYINT UNSIGNED NULL  CHECK (month_end   IS NULL OR month_end   BETWEEN 1 AND 12)
  fixed_day     TINYINT UNSIGNED NULL  CHECK (fixed_day   IS NULL OR fixed_day   BETWEEN 1 AND 31)
  schedule_note VARCHAR(150) NULL       -- 'Date varies yearly'
  CHECK (month_end IS NULL OR month_start IS NOT NULL)
  INDEX (municipality_id), INDEX (month_start)
```

#### Users & engagement
```
users
  user_id INT UNSIGNED PK AI
  email VARCHAR(255) NOT NULL UNIQUE           -- no extra idx_email (finding #15)
  password_hash VARCHAR(255) NOT NULL
  first_name, last_name VARCHAR(100) NOT NULL
  phone VARCHAR(30) NULL, city VARCHAR(150) NULL, bio TEXT NULL, avatar_url VARCHAR(255) NULL
  is_active BOOLEAN NOT NULL DEFAULT 1
  last_login_at DATETIME NULL
  created_at, updated_at

reviews
  review_id INT UNSIGNED PK AI
  user_id  FK→users          ON DELETE CASCADE
  spot_id  FK→tourist_spots  ON DELETE CASCADE
  rating   TINYINT UNSIGNED NOT NULL  CHECK (rating BETWEEN 1 AND 5)
  body     TEXT NOT NULL              CHECK (CHAR_LENGTH(body) BETWEEN 10 AND 1000)
  photo_url VARCHAR(255) NULL
  created_at DATETIME NOT NULL, updated_at DATETIME NULL
  UNIQUE (user_id, spot_id), INDEX (spot_id, created_at)

saved_spots
  user_id FK CASCADE, spot_id FK CASCADE, saved_at DATETIME NOT NULL
  PRIMARY KEY (user_id, spot_id), INDEX (spot_id)      -- INDEX(spot_id) serves "most saved" queries
```

#### Tours & bookings
```
tour_badges  (badge_id TINYINT PK AI, label VARCHAR(40) UNIQUE, color_hex CHAR(7) NOT NULL CHECK (color_hex REGEXP '^#[0-9A-Fa-f]{6}$'))

tours
  tour_id SMALLINT UNSIGNED PK AI
  municipality_id FK→municipalities ON DELETE RESTRICT     -- where the tour happens (replaces `location` text)
  badge_id        TINYINT UNSIGNED NULL FK→tour_badges ON DELETE SET NULL
  slug UNIQUE, name VARCHAR(200) NOT NULL
  duration_hours_min DECIMAL(3,1) NOT NULL CHECK (duration_hours_min > 0)
  duration_hours_max DECIMAL(3,1) NULL     CHECK (duration_hours_max IS NULL OR duration_hours_max >= duration_hours_min)
  price_per_guest    DECIMAL(10,2) NOT NULL CHECK (price_per_guest >= 0)
  max_guests_per_slot SMALLINT UNSIGNED NOT NULL DEFAULT 30 CHECK (max_guests_per_slot > 0)
  image VARCHAR(255) NOT NULL, meeting_point VARCHAR(200) NOT NULL
  is_active BOOLEAN NOT NULL DEFAULT 1, created_at

tour_spots       (tour_id FK CASCADE, spot_id FK RESTRICT, stop_order TINYINT UNSIGNED NOT NULL,
                  PRIMARY KEY (tour_id, spot_id), UNIQUE (tour_id, stop_order))
tour_inclusions  (inclusion_id PK, tour_id FK CASCADE, item VARCHAR(150) NOT NULL, sort_order TINYINT, UNIQUE (tour_id, item))
time_slots       (slot_id TINYINT PK AI, start_time TIME NOT NULL UNIQUE, label VARCHAR(40) NOT NULL, icon VARCHAR(8) NULL)
                 -- seed 06:00 Sunrise Tour 🌅, 08:00 Morning Tour ☀️, 13:00 Afternoon Tour 🌤️ (emoji = utf8mb4 demo)
addons           (addon_id TINYINT PK AI, code VARCHAR(40) UNIQUE, name, description, price DECIMAL(10,2) CHECK (price >= 0), is_active)

promos
  code VARCHAR(40) PRIMARY KEY                            -- natural key on purpose
  discount_type ENUM('percent','fixed') NOT NULL
  value DECIMAL(10,2) NOT NULL CHECK (value > 0)
  label VARCHAR(120) NOT NULL, is_active BOOLEAN NOT NULL DEFAULT 1
  starts_at DATETIME NULL, expires_at DATETIME NULL
  CHECK (discount_type = 'fixed' OR value <= 100)
  CHECK (starts_at IS NULL OR expires_at IS NULL OR expires_at > starts_at)

bookings
  booking_id INT UNSIGNED PK AI
  reference  CHAR(10) NOT NULL UNIQUE                     -- 'TPG-AB12C3' (candidate key)
  user_id    INT UNSIGNED NULL FK→users ON DELETE SET NULL    -- guests allowed; keeps financial record if user deleted
  tour_id    FK→tours      ON DELETE RESTRICT
  slot_id    FK→time_slots ON DELETE RESTRICT
  tour_date  DATE NOT NULL
  adults   TINYINT UNSIGNED NOT NULL CHECK (adults BETWEEN 1 AND 20)
  children TINYINT UNSIGNED NOT NULL DEFAULT 0 CHECK (children <= 20)
  infants  TINYINT UNSIGNED NOT NULL DEFAULT 0 CHECK (infants <= 20)
  unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0)   -- snapshot of tour price
  promo_code VARCHAR(40) NULL FK→promos ON DELETE SET NULL
  discount   DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (discount >= 0)
  total      DECIMAL(10,2) NOT NULL CHECK (total >= 0)
  status     ENUM('upcoming','completed','cancelled') NOT NULL DEFAULT 'upcoming'
  contact_name VARCHAR(150) NOT NULL, contact_email VARCHAR(255) NOT NULL, contact_phone VARCHAR(30) NOT NULL
  special_requests TEXT NULL
  booked_at DATETIME NOT NULL, cancelled_at DATETIME NULL
  CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL))
  INDEX (user_id, status), INDEX (tour_id, tour_date, slot_id)
  -- "tour_date must be in the future" is a TRIGGER, not a CHECK (CURDATE() is non-deterministic). Section 4.8.

booking_addons (booking_id FK CASCADE, addon_id FK RESTRICT, price_charged DECIMAL(10,2) NOT NULL CHECK (price_charged >= 0),
                PRIMARY KEY (booking_id, addon_id))
```

#### Other
```
contact_messages
  message_id PK, user_id INT UNSIGNED NULL FK→users ON DELETE SET NULL,
  first_name, last_name, email, subject VARCHAR(80), message TEXT, ip_address VARCHAR(45) NULL,
  is_read BOOLEAN DEFAULT 0, submitted_at DATETIME NOT NULL
  INDEX (submitted_at), INDEX (ip_address, submitted_at)

audit_log
  audit_id    BIGINT UNSIGNED PK AI
  table_name  VARCHAR(64) NOT NULL
  record_id   VARCHAR(64) NOT NULL
  action      ENUM('INSERT','UPDATE','DELETE') NOT NULL
  app_user_id INT UNSIGNED NULL         -- NO FK on purpose: the audit trail must survive user deletion
  db_user     VARCHAR(100) NOT NULL     -- CURRENT_USER(), set by the trigger
  old_values  LONGTEXT NULL CHECK (old_values IS NULL OR JSON_VALID(old_values))
  new_values  LONGTEXT NULL CHECK (new_values IS NULL OR JSON_VALID(new_values))
  changed_at  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
  INDEX (table_name, record_id), INDEX (changed_at)

login_attempts   (optional, Should-level)
  attempt_id PK, email VARCHAR(255), ip_address VARCHAR(45), succeeded BOOLEAN, attempted_at DATETIME
  INDEX (email, attempted_at), INDEX (ip_address, attempted_at)
```

**Table count:** v1 = 14 → v2 = 29 (28 without `login_attempts`).

### 4.4 FK action cheat-sheet (explain each choice in the docs)
| Action | Used on | Reason |
|---|---|---|
| `RESTRICT` | content → municipality, spot → category, bookings → tour/slot, booking_addons → addon | You must not delete a town that still has spots, or a tour that has bookings. Show the error 1451 live. |
| `CASCADE` | child rows (fees, images, tips, inclusions, junctions), reviews/saved → user/spot | The child has no meaning without its parent. |
| `SET NULL` | bookings → user, bookings → promo, festivals → featured delicacy, contact → user, province → capital | Keep the record and drop only the link. |

### 4.5 Indexes
- Listed inline above. Additional rules: no duplicate indexes, and composite index column order follows the WHERE/ORDER BY pattern (leftmost prefix).
- Note for the docs: InnoDB creates an index for each FK automatically if none exists, and a composite PK `(a, b)` already serves lookups on `a`.
- `09_performance.sql` shows `EXPLAIN` for: spots by municipality+category, FULLTEXT search vs `LIKE '%…%'`, festivals by month, bookings by tour/date. **Caveat to state honestly:** with about 15 spots the optimizer may still choose a full scan. Show `possible_keys`/`key` and explain that it matters as the data grows.

### 4.6 Views (`sql/06_views.sql`)
| View | Contents | Used by |
|---|---|---|
| `v_municipality_directory` | municipality + district + lgu_type + latest census population + counts of spots / delicacies / festivals | Towns page, query pack |
| `v_district_summary` | per district: number of towns, total population (latest census), total area, barangays, spots, delicacies, festivals, avg spot rating | Home "by district" section |
| `v_spot_cards` | spot + municipality + district + category + `avg_rating` + `review_count` + `save_count` + `min_fee` + `is_free` | spots list/get API |
| `v_tour_cards` | tour + municipality + badge + inclusions (GROUP_CONCAT) + avg rating of visited spots | plan.html API |
| `v_festival_calendar` | festival + municipality + `MONTHNAME`-style label + featured delicacy | festivals API, "what's on in May" |
| `v_municipality_activities` | `UNION` of spot activities and festival activities per municipality | municipality page "Things to do" |
| `v_booking_details` | booking + tour + slot + municipality + user name + add-on names/total | profile bookings, reports |
| `v_public_reviews` | review + reviewer first name + last initial (no email) | read-only reporting role |

MariaDB 10.4 has **no `JSON_ARRAYAGG`** (added in 10.5). Use `GROUP_CONCAT(... ORDER BY ... SEPARATOR '||')`, or assemble arrays in PHP.

### 4.7 Stored functions & procedures (`sql/07_routines.sql`)
| Routine | Purpose | Used by |
|---|---|---|
| `fn_distance_km(lat1, lng1, lat2, lng2)` DETERMINISTIC | Haversine distance | nearby-spots feature, query pack |
| `sp_nearby_spots(p_slug, p_radius_km)` | Spots within N km of a spot, ordered by distance | `api/spots/nearby.php` → "Nearby" section on details.html |
| `sp_cancel_booking(p_booking_id, p_user_id)` | Checks ownership + status, sets `cancelled`; `SIGNAL` on violation | `api/bookings/cancel.php` |
| `sp_sales_report(p_year)` | Monthly bookings, guests, revenue per tour (excluding cancelled) | query pack / panel demo |
| `sp_municipality_profile(p_slug)` *(optional)* | Several result sets (info, spots, delicacies, festivals) | phpMyAdmin demo only |

Keep booking **pricing** in PHP (promo + add-on math already works there). The procedure demo is about cancel/report/nearby, not about rewriting checkout.

### 4.8 Triggers (`sql/08_triggers.sql` — runs **after** the seeds)
| Trigger | Rule |
|---|---|
| `trg_bookings_bi_validate` (BEFORE INSERT) | `tour_date > CURDATE()`, otherwise `SIGNAL SQLSTATE '45000'`. Defense in depth on top of the PHP check. Demonstrates why a trigger is needed here when a CHECK can't do it. |
| `trg_bookings_bu_status` (BEFORE UPDATE) | Enforce the state machine: `upcoming → completed/cancelled` only; `cancelled` and `completed` are final. Set `cancelled_at = NOW()` on cancel. |
| `trg_bookings_ai/au/ad`, `trg_reviews_ai/au/ad`, `trg_users_ai/au/ad` | Write `audit_log` rows using `JSON_OBJECT(...)` (available in 10.4). **Never include `password_hash`.** Log `"password_changed": true` instead. `app_user_id` comes from the session variable `@app_user_id`, which PHP sets per request. |
| *(optional)* `trg_reviews_bi_active_spot` | Block reviews on spots with `is_active = 0`. |

Triggers run with their **DEFINER's** privileges. So the app account needs **no** INSERT on `audit_log`, which keeps the audit log append-only from the app's side. Good security talking point.

The triggers file runs after the seeds because historical `completed` demo bookings have past dates and would otherwise be rejected by the date trigger. Put a comment in the build script saying so.

### 4.9 Security (`sql/09_security.sql`, run as root; plus small app changes)
**Accounts & roles** (MariaDB 10.4 syntax: `CREATE ROLE`, `GRANT role TO user`, `SET DEFAULT ROLE role FOR user`):

| Role → account | Privileges |
|---|---|
| `role_tara_app` → `tara_app@localhost` (used by PHP) | `SELECT` on all catalog/reference tables and views; `SELECT, INSERT, UPDATE, DELETE` only on `users, reviews, saved_spots, bookings, booking_addons, contact_messages, login_attempts`; `EXECUTE` on the routines. **No** DDL, **no** catalog writes, **no** `audit_log` access. |
| `role_tara_report` → `tara_report@localhost` (panel / read-only) | `SELECT` on `v_*` views only, plus a **column-level** grant on `users` (`user_id, first_name, last_name, city, created_at`). Demonstrates column privileges and that it can't read `password_hash`. |
| `role_tara_admin` → `tara_admin@localhost` (content manager / DBA) | `ALL PRIVILEGES ON tara_pangasinan.*`. This is the phpMyAdmin login for catalog CRUD (the "admin screen" the instructor said can be the DBMS). |

- Passwords in the script are placeholders (`'CHANGE_ME_…'`). The real app password goes only into the git-ignored `config/database.php`.
- `08_security.sql` in the query pack demonstrates `SHOW GRANTS`, then a **denied** `DELETE FROM tourist_spots` as `tara_app` (error 1142) and a denied `SELECT password_hash` as `tara_report`.
- Optional, with a warning: setting a root password breaks XAMPP phpMyAdmin until `config.inc.php` is updated. Document it; don't do it automatically.

**App-side hardening (small):**
- `config/database.php` → `tara_app` credentials. Add `.gitignore` (`config/database.php`, `backups/`) and `config/database.example.php`. `git rm --cached config/database.php` (ask the user first).
- `includes/db.php`: after a logged-in session is known, run `SET @app_user_id = ?` (prepared). Note: `tours.php` includes `db.php` before `session.php`, so do this in a small helper called after the session starts, not at connect time.
- Map DB errors to clean JSON (new helper, e.g. `includes/db_errors.php`, keyed on `$e->errorInfo[1]`): `1062` duplicate → 409, `1451`/`1452` FK → 409/422, `4025` (MariaDB CHECK) / `3819` (MySQL CHECK) → 422, `1644` (`SIGNAL`) → 422 with the trigger's `MESSAGE_TEXT`. Never echo raw SQL errors.
- `.htaccess` with `Require all denied` inside `sql/`, `config/`, `includes/`, `docs/`, `scripts/`, `backups/`. PHP `require` still works; only HTTP access is blocked. Remove the `Access-Control-Allow-Origin: *` block.
- Optional (Should): login throttling with `login_attempts`, e.g. max 5 failed attempts per email per 15 minutes, same pattern as the existing contact-form rate limit.
- Already in place (document it, don't rebuild it): bcrypt hashing, `session_regenerate_id(true)` on login/register, HttpOnly + SameSite cookie, real prepared statements, server-side price recomputation.

---

## 5. Seed data plan

### 5.1 Reference data — `02_seed_reference.sql`
**Province:** Pangasinan, Region I (Ilocos Region), capital = Lingayen (set by `UPDATE` after the municipalities are inserted).

**Districts & municipalities** (all 48 LGUs = 44 municipalities + 4 cities). **Verified 2026-12-09 against Wikipedia's "Legislative districts of Pangasinan" (20th Congress).**

| District | Municipalities / cities |
|---|---|
| 1st | Agno, **Alaminos City**, Anda, Bani, Bolinao, Burgos, Dasol, Infanta, Mabini, Sual |
| 2nd | Aguilar, Basista, Binmaley, Bugallon, Labrador, **Lingayen** (capital), Mangatarem, Urbiztondo |
| 3rd | Bayambang, Calasiao, Malasiqui, Mapandan, **San Carlos City**, Santa Barbara |
| 4th | **Dagupan City** (independent component city), Manaoag, Mangaldan, San Fabian, San Jacinto |
| 5th | Alcala, Bautista, Binalonan, Laoac, Pozorrubio, Santo Tomas, Sison, **Urdaneta City**, Villasis |
| 6th | Asingan, Balungao, Natividad, Rosales, San Manuel, San Nicolas, San Quintin, Santa Maria, Tayug, Umingan |

- `lgu_type`: Dagupan = `Independent Component City`; Alaminos, San Carlos, Urdaneta = `Component City`; all others = `Municipality`.
- **The dataset is ready in [`docs/DBA/data/`](data/README.md)** (built 2026-12-09). Generate the reference seed from these CSVs; don't re-research.
  - `districts.csv` (6 rows)
  - `municipalities.csv` (48 rows): type, income class, area, barangays, ZIP, coordinates, tagline, source URL
  - `municipality_populations.csv` (144 rows): 2015 / 2020 / 2024 census
  - `content_candidates.csv`: 110 new spot/delicacy/festival ideas
- **Its totals are verified:** Σ population 2015 = 2,956,726, 2020 = 3,163,190, 2024 = 3,188,540; Σ area = 5,450.59 km²; Σ barangays = 1,364. All 48 ZIP codes are distinct.
- **Caveats:** check the income class against DOF-BLGF before presenting it as current (Wikipedia shows no year). District descriptions and taglines are draft wording. The data README lists every source conflict and how it was resolved. Copy the sources into `02-DATA-DICTIONARY.md`. **Never invent figures**; anything not in the dataset stays `NULL`.
- Wikipedia's district page also mentions a proposed reapportionment bill. It is not enacted, so ignore it but mention it as "subject to change".

**Other lookups:** categories (Nature, Beach, Historical, Religious); activities (deduplicated from `spots.json`: 42 distinct strings today, merge only exact duplicates); tour_badges (from the badge/badge_color pairs in `seed-lookups.sql`); time_slots (3 rows); addons (5, from `seed-lookups.sql`); promos (`TARA10`, `PANGASINAN`, `FIRSTTIME`, plus **one expired promo** such as `SUMMER2026`, expiring 2026-06-30, for the "active promos" query).

### 5.2 Catalog — `03_seed_catalog.sql` (source: `data/spots.json`, never the old `.sql` dumps)
| spots.json record | → v2 |
|---|---|
| `category` Nature/Beach/Historical (15) | `tourist_spots`, **14 after dropping `cape-bojeador`** |
| `category` Food (5): pangasinan-longganisa, pigar-pigar, puto-calasiao, tupig, pangasinan-bangus | `delicacies` |
| `category` Festival (5): bangus-festival, bagoong-festival, pista-y-dayat, puto-festival, talong-festival | `festivals`. Bangus Festival → `featured_delicacy` Dagupan Bangus; Puto Festival → Puto Calasiao |
| `location` | `municipality_id` (`"Alaminos"` and `"Alaminos City"` both → Alaminos City) |
| `entrance` | `spot_fees` rows. E.g. hundred-islands → Adult 200, Child 100. bolinao-falls → Per person 30–50. cape-bolinao → Exterior 0 + Lighthouse climb 20. `"Free"` → Entrance 0. `"Free (Resort fees vary)"` → Entrance 0 + note |
| `hours` | `"Open Daily 7AM – 5PM"` → 07:00/17:00; `"Open 24 hours"` → `is_open_24h = 1`; anything else → `schedule_note`. For delicacies → `where_to_buy` text |
| `stats` | `Location`/`Rating` → dropped (derivable). `Type` → `spot_type`/`delicacy_type`. `Built`/`Founded` → `year_established`. `Best Time` → `best_time_to_visit`. `Month`/`Date` → `festivals.month_start`/`month_end`/`fixed_day` (Bangus Apr–May; Pista'y Dayat May, day 1; Puto Dec; Talong Jan; Bagoong NULL + "Date varies"). `Islands`/`Falls`/`Height` → fold into `spot_type` or the description |
| `activities[]` | `spot_activities` / `festival_activities`. Activities of delicacies are dropped |
| `gallery[]`, `tips[]` | `spot_images`, `spot_tips` (spots only) |
| `rating`, `reviews` (fake numbers) | **dropped**. Ratings now come from real `reviews` |

- Generate the SQL **with a script** that reads `spots.json` (keep the generator in `scripts/`, run Python with `-I` or use PHP CLI). Then **review and commit the generated `.sql`**, so the seed stays readable for the panel.
- Keep `₱`, `–` and `'` correct. Escape `'` as `''` in SQL literals. Save as **UTF-8 without BOM**.
- **Optional "we decide what else to add" content:** pick rows from `docs/DBA/data/content_candidates.csv`. It has 110 new candidates across 40 towns, e.g. Umbrella Rocks (Agno), Manleluag Hot Spring (Mangatarem), Mangaldan's *pindang* and Pindang Festival, and Bayambang's Malangsi Fishtival. Each needs an original short description and a usable image before seeding. Confirm the 14 `summary-only (verify)` rows first. A sensible target is about 1–2 new spots per district so every district has content of each kind.

### 5.3 Tours — `04_seed_tours.sql` (source: the `tours` INSERTs in `sql/seed-lookups.sql`)
- `location` → `municipality_id`. `includes` JSON → `tour_inclusions`. `badge`/`badge_color` → `badge_id`. `"6–8 hours"` → min 6 / max 8. `price` → `price_per_guest`. Drop `rating`/`reviews_count`.
- `tour_spots`: tours whose slug equals a spot slug → that spot (stop 1). Combo tours: `enchanted-cave` → enchanted-cave + bolinao-falls; `pangasinan-capitol` → pangasinan-capitol + lingayen-gulf. Festival/food tours have no spot stops (municipality only). **Drop the `cape-bojeador` tour.**

### 5.4 Demo data — `05_seed_demo.sql` (deterministic)
- **No `NOW()`** anywhere. Use fixed timestamps (e.g. `'2026-11-03 09:15:00'`).
- About 10 users (reuse the documented demo hash for `panelpass1` from the old `seed-demo.sql`; keep `demo@panel.test`).
- About 40 reviews spread across most spots, so ratings vary. Some spots get 0 reviews on purpose, for the `LEFT JOIN … IS NULL` query.
- `saved_spots`: a few per user.
- About 15 bookings across statuses: `completed` (2026 dates), `upcoming` (dates **after the expected presentation**, e.g. 2027-03 to 2027-06), at least one `cancelled` (with `cancelled_at`), at least one with a promo and add-ons, and at least one guest booking (`user_id NULL`).
- 3–5 `contact_messages`.

---

## 6. Query pack (the "ready queries with expected results")

Files in `sql/queries/`. Each query has a header comment: **ID, purpose, DBA concept, expected row count**. Every query has an `ORDER BY` so results are deterministic. After seeding, run them all with `mysql --table` and paste the **real** output into `docs/DBA/03-QUERY-PACK.md` under each query. **Never type expected results by hand.**

| File | Must include |
|---|---|
| `01_crud.sql` | For **municipalities, tourist_spots (+fees/activities in one transaction), delicacies, festivals, users, reviews, bookings (+addons), saved_spots**: INSERT / SELECT / UPDATE / DELETE. Wrap each demo in `START TRANSACTION … ROLLBACK` so the pack can run repeatedly without changing data. Include **expected failures**: delete a municipality that has spots → 1451; duplicate review → 1062; rating 6 → 4025; booking with a past date → 1644 from the trigger; child row with a missing parent → 1452. |
| `02_joins.sql` | Spot → municipality → district → province breadcrumb; INNER vs LEFT JOIN (municipalities with **no** tourist spot: 39 of 48 with the default seed; 36 have no content of any kind); tours with their stops in order; bookings with add-on names. |
| `03_aggregates.sql` | Counts per district/municipality; avg rating per category; `HAVING` (towns with ≥ 2 spots); revenue per tour excluding cancelled; most-saved spots. **Province totals derived from towns:** `SUM(population)` per census year must equal 2,956,726 / 3,163,190 / 3,188,540, `SUM(land_area_km2)` = 5,450.59, `SUM(barangay_count)` = 1,364. Also: population density per town, and the largest / most populous town per district. |
| `04_subqueries.sql` | Spots rated above the province average; `EXISTS`/`NOT EXISTS` (users who booked but never reviewed); correlated subquery (each town's best spot); `IN` (festivals in towns that also have beaches). |
| `05_advanced.sql` | Population growth per town across 2015 → 2020 → 2024 with `LAG() OVER (PARTITION BY municipality ORDER BY census_year)`, and the fastest-growing / shrinking towns (expected: exactly Balungao and Santo Tomas declined 2015→2020; exactly Agno, Burgos, Sison and Sual declined 2020→2024). CTE + window: top spot per district (`RANK() OVER (PARTITION BY district …)`); running monthly revenue (`SUM() OVER`); `CASE` (price bands); `UNION` (all things to do in Bolinao); date functions (festivals happening in a given month, upcoming bookings in the next 30 days relative to a fixed date). |
| `06_views_routines.sql` | `SELECT` from each view; `CALL sp_nearby_spots('hundred-islands', 30)`; `CALL sp_sales_report(2026)`; `SELECT fn_distance_km(...)`. |
| `07_transactions.sql` | ACID walkthrough: `START TRANSACTION` → booking + add-ons → `SAVEPOINT` → `ROLLBACK TO` → `COMMIT`. **Two-session lock demo** (two phpMyAdmin tabs): session A runs `SELECT … FOR UPDATE` on a tour slot, session B blocks until A commits. Show `@@tx_isolation` (REPEATABLE READ). |
| `08_security.sql` | `SHOW GRANTS FOR` each account; denied statements as `tara_app`/`tara_report`; `SELECT` from `audit_log` after an update/cancel. |
| `09_performance.sql` | `EXPLAIN` on the indexed queries; FULLTEXT `MATCH … AGAINST` vs `LIKE '%bangus%'`. |

Plus **`sql/tests/verify.sql`**: expected row count per table, an orphan check for every FK (`LEFT JOIN … WHERE parent IS NULL` → 0 rows), "every spot has ≥ 1 image", "no mojibake" (`WHERE description LIKE '%Γ%'` → 0 rows), "all 48 municipalities exist / 6 districts", the province totals from `docs/DBA/data/README.md` (population per census year, area, barangays) and `COUNT(DISTINCT zip_code) = 48`. Each check prints `PASS`/`FAIL`.

### CRUD coverage matrix (put this in the docs too)
| Entity | Create | Read | Update | Delete | Where |
|---|---|---|---|---|---|
| municipalities, spots, delicacies, festivals, tours | ✔ | ✔ | ✔ | ✔ | phpMyAdmin as `tara_admin` + `01_crud.sql`; **Read** also via the app |
| users | register | profile | profile update | *(Should)* delete account → shows CASCADE/SET NULL | app + SQL |
| reviews | ✔ | ✔ | ✔ | ✔ | app (already exists) + SQL |
| bookings | checkout | profile | reschedule / cancel | delete | app (already exists) + SQL |
| saved_spots | save | saved page | — | unsave | app + SQL |
| contact_messages | contact form | phpMyAdmin | mark read | — | app + SQL |

---

## 7. App changes (keep them small; Phases 7–8)

### 7.1 API (`api/`)
**New**
- `locations/districts.php`: from `v_district_summary`.
- `locations/municipalities.php?district=1&search=`: from `v_municipality_directory`.
- `locations/municipality.php?slug=bolinao`: profile + spots + delicacies + festivals + activities.
- `delicacies/list.php?municipality=`, `festivals/list.php?month=&municipality=`.
- `spots/nearby.php?id=<slug>&km=30`: `CALL sp_nearby_spots`.
- *(Should)* `profile/delete.php`: password-confirmed account deletion.

**Changed**
- `spots/list.php`, `spots/get.php`: read from `v_spot_cards`. New filters `municipality`, `district`. Categories come from the table, not a hard-coded array. FULLTEXT search with a `LIKE` fallback for terms under 3 characters. **Keep the response keys** (`id` = slug, `title`, `location` = municipality name, `category`, `rating`, `reviews`, `shortDesc`, `activities`, `gallery`, `tips`, `stats`). Add `municipality: {slug, name}`, `district: {no, name}`, `fees: [...]`. Synthesize `stats` from the columns (Location, Type, Built, Best Time). `rating` can now be `null`/0, so the UI must show "No reviews yet".
- `spots/tours.php`: badges, inclusions, time slots and municipality come from the DB (no hard-coded `$time_slots`).
- `bookings/create.php`: slug → `tour_id`; the posted `time` value → `slot_id` via `time_slots` (or accept `slot_id`); store `unit_price`. Do a **capacity check inside the transaction** with `SELECT COALESCE(SUM(adults+children),0) … FOR UPDATE` against `max_guests_per_slot`. Map trigger errors through `db_errors.php`.
- `bookings/cancel.php` → `CALL sp_cancel_booking(?, ?)`. `bookings/list.php` → `v_booking_details`. `bookings/update.php` → slot FK.
- `reviews/create|update|delete.php`: **remove** the `UPDATE spots SET rating…` blocks (the view computes ratings now). Translate slug → `spot_id`.
- `saved/toggle.php`, `saved/list.php`: translate slug ↔ `spot_id`.
- `auth/login.php`: set `last_login_at`; optional `login_attempts` throttle. `contact/submit.php`: store `user_id` when logged in. `profile/*`: column renames.
- Delete `js/update-reviews.js` (dead script with a hard-coded local path).

### 7.2 Frontend (vanilla, minimal styling — reuse existing CSS variables/components)
- **New `municipalities.html`** ("Towns"): province intro → six district sections → municipality cards (name, City/Municipality badge, counts of spots/delicacies/festivals). District filter + search box. This becomes the **first browse step** the instructor asked for.
- **New `municipality.html?slug=`**: town info (district, type, population/area/class/ZIP when present, description). Sections: Tourist Spots (cards → `details.html`), Delicacies, Festivals (with months), Things to Do. Empty states for towns without content.
- `components/navbar.html`: add **Towns** as the second link.
- `home.html`: add an "Explore by District" section right after the hero (data from `v_district_summary`). Food/Festival tiles link to town pages or the new lists.
- `explore.html`: municipality/district dropdown filter. Category chips load from the API. Food/Festival chips are removed or redirected.
- `details.html`: breadcrumb **Pangasinan › 1st District › Bolinao › Patar Beach**; "Nearby spots" (from `sp_nearby_spots`); "More in {town}".
- `plan.html`: show the tour's municipality; time slots from the API. `map.html`: show the municipality in popups (optional: color markers by district).

---

## 8. Target file layout

```
sql/
├── legacy/                 # v1 files moved here unchanged (git mv) — the "before" for the presentation
├── 00_database.sql         # DROP/CREATE DATABASE tara_pangasinan CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci
├── 01_schema.sql
├── 02_seed_reference.sql
├── 03_seed_catalog.sql
├── 04_seed_tours.sql
├── 05_seed_demo.sql
├── 06_views.sql
├── 07_routines.sql         # uses DELIMITER $$ (phpMyAdmin: set the Delimiter box instead)
├── 08_triggers.sql         # after seeds — see 4.8
├── 09_security.sql         # run as root
├── queries/01_crud.sql … 09_performance.sql
└── tests/verify.sql
scripts/
├── gen_catalog_seed.(py|php)   # spots.json → 03_seed_catalog.sql
├── build-db.ps1                # runs 00→09 + verify with C:\xampp\mysql\bin\mysql.exe --default-character-set=utf8mb4
├── backup-db.ps1               # mysqldump --single-transaction --routines --triggers --events --databases tara_pangasinan
│                               #           --default-character-set=utf8mb4 --result-file=backups\tara_<yyyyMMdd_HHmm>.sql
└── restore-db.ps1              # restores into tara_pangasinan_restore, then runs tests/verify.sql against it
backups/                        # git-ignored, .htaccess-denied
docs/DBA/
├── DBA_REDEVELOPMENT_HANDOFF.md   # this file
├── data/                          # sourced reference dataset (CSV) + README with sources and checks
│   ├── districts.csv, municipalities.csv, municipality_populations.csv, content_candidates.csv
│   └── README.md
├── 01-NORMALIZATION.md            # v1 audit (Section 3) + UNF→1NF→2NF→3NF walk (Section 13)
├── 02-DATA-DICTIONARY.md          # per table: column, type, null, key, default, meaning; data sources
├── 03-QUERY-PACK.md               # every query + its real output
├── 04-SECURITY.md                 # accounts/roles/grants, audit, app hardening
├── 05-BACKUP-RECOVERY.md          # backup/restore procedure + the UTF-16 lesson
└── 06-DEMO-SCRIPT.md              # presentation run-sheet
```

**Running SQL files on Windows:** don't pipe through PowerShell (`Get-Content x.sql | mysql` re-encodes and breaks `₱`). Use `mysql.exe --default-character-set=utf8mb4 -u root -e "source C:/full/path/01_schema.sql"`, or `cmd /c "mysql ... < file.sql"`. For dumps, always use `--result-file`, never `>`. That redirect is exactly how `seed-spots.sql` turned into UTF-16.

---

## 9. Phased plan

| Phase | Work | Acceptance check |
|---|---|---|
| **0. Prep** | Branch `dba/v2-database`. Ask about the uncommitted changes (Section 1.2). `git mv` the v1 SQL into `sql/legacy/`. Add `.gitignore`, `config/database.example.php`, and folder `.htaccess` denies. Start XAMPP MySQL and confirm `SELECT VERSION()` = 10.4.x. | Visiting `/sql/legacy/seed-demo.sql` in the browser returns 403. App still runs on v1. |
| **1. Normalization doc** | Write `01-NORMALIZATION.md`: findings table (Section 3) + UNF→3NF walk (Section 13). | Every v2 table traces back to a finding or to the hierarchy requirement. |
| **2. Schema** | `00_database.sql`, `01_schema.sql` per Section 4.3. | Builds cleanly on MariaDB 10.4; `SHOW CREATE TABLE` shows every named FK and CHECK. |
| **3. Seeds** | Generator script + `02`–`05` seeds. | 1 province, 6 districts, 48 towns, 144 census rows whose sums match the published totals, 14 spots, 5 delicacies, 5 festivals (plus any approved candidates), 24 tours (25 in v1 minus cape-bojeador); no mojibake; `verify.sql` all PASS. |
| **4. Views, routines, triggers** | `06`–`08`. | Each view returns rows. `CALL`s work. Past-date booking insert fails with 1644. Cancel sets `cancelled_at`. `audit_log` fills on update. |
| **5. Security** | `09_security.sql`; app switched to `tara_app`; `db_errors.php`; `@app_user_id`. | `SHOW GRANTS` matches 4.9; denied statements fail as expected; app still works logged in and out. |
| **6. Query pack** | `sql/queries/*` + `03-QUERY-PACK.md` with real outputs; `build-db.ps1`. | A fresh `build-db.ps1` followed by running the pack reproduces exactly the documented results. |
| **7. API refactor** | Section 7.1. | Every existing page works with no console errors. New endpoints return data. Old JSON keys are unchanged. |
| **8. Frontend** | Section 7.2. | Flow Home → Towns → District → Town → Spot → Details works; breadcrumb correct; empty towns show an empty state. |
| **9. Backup & docs** | Backup/restore scripts; `02`, `04`, `05`, `06` docs; optional Mermaid ERD. | Restore into `tara_pangasinan_restore` passes `verify.sql`. |

**For next week's progress check, aim for Phases 0–3 plus a first slice of Phase 6** (about 10 queries with real results). That shows the instructor the new hierarchy and the normalization in phpMyAdmin, which is what they said matters most. The app can keep running on v1 (from `sql/legacy/`) until Phase 7.

---

## 10. DBA concept coverage matrix

The team's DBA syllabus wasn't available. Check this list against what the course actually covered and drop or add items. Priority: **Must** = asked for directly by the instructor; **Should** = standard DBA lesson, cheap here; **Could** = nice extra.

| Concept | Where it's shown | Priority |
|---|---|---|
| Normalization 1NF→3NF (and the 2NF check) | `01-NORMALIZATION.md`, v2 schema | Must |
| Entity identification / missing entities | provinces, districts, municipalities, delicacies, festivals | Must |
| Keys: PK, FK, candidate, surrogate vs natural, composite | slugs, `promos.code`, junction PKs | Must |
| Integrity constraints: NOT NULL, UNIQUE, CHECK, FK actions | schema + negative tests | Must |
| CRUD | `01_crud.sql`, app flows, CRUD matrix | Must |
| Joins / aggregates / subqueries with expected results | query pack | Must |
| Security: accounts, roles, GRANT/REVOKE, least privilege, column privileges | `09_security.sql`, `04-SECURITY.md` | Must |
| SQL injection prevention, password hashing | PHP layer (exists) + doc | Must |
| Views | `06_views.sql`, used by the API | Should |
| Transactions & ACID, savepoints | booking create, `07_transactions.sql` | Should |
| Concurrency & locking (`FOR UPDATE`, isolation levels) | capacity check + two-session demo | Should |
| Stored procedures & functions | `07_routines.sql` | Should |
| Triggers & auditing | `08_triggers.sql`, `audit_log` | Should |
| Indexing & `EXPLAIN` | `09_performance.sql` | Should |
| Backup & recovery | scripts + `05-BACKUP-RECOVERY.md` | Should |
| Character sets & collation (the UTF-16/mojibake lesson) | `05-BACKUP-RECOVERY.md` | Could |
| CTEs, window functions, full-text search | query pack | Could |
| Data dictionary | `02-DATA-DICTIONARY.md` | Could |
| ERD (Mermaid `erDiagram`) | `01-NORMALIZATION.md` | Could (instructor said not needed) |

---

## 11. Compatibility gotchas (MariaDB 10.4 vs MySQL 8, Windows)
- **CHECK constraints** are enforced on MariaDB ≥ 10.2.1 and MySQL ≥ 8.0.16. The error codes differ: **4025** (MariaDB) vs **3819** (MySQL).
- **MySQL 8 forbids FK referential actions on columns used in a CHECK.** Never put `user_id`, `promo_code`, `badge_id` or `featured_delicacy_id` inside a CHECK. The schema above respects this.
- A CHECK can't call non-deterministic functions such as `CURDATE()`. Use a trigger (Section 4.8).
- `JSON_ARRAYAGG`/`JSON_OBJECTAGG`: **MariaDB 10.5+ only.** `JSON_OBJECT`/`JSON_VALID` are fine on 10.4.
- No `INSERT … RETURNING` on 10.4. Keep using `lastInsertId()`.
- Roles: MariaDB uses `SET DEFAULT ROLE r FOR u@h`; MySQL uses `SET DEFAULT ROLE r TO u@h`. Target MariaDB and note the MySQL form in the doc.
- Skip MariaDB-only **system-versioned tables**: a groupmate on MySQL couldn't import them. The audit triggers cover the same lesson portably.
- `mysqldump` writes `DEFINER=` clauses on views, routines and triggers. Restoring as another user can fail; mention it in the backup doc.
- InnoDB FULLTEXT ignores tokens under 3 characters (`innodb_ft_min_token_size`) and stopwords, so keep the `LIKE` fallback.
- phpMyAdmin import: files with `DELIMITER` work, but for pasted routines use the SQL tab's **Delimiter** box.

---

## 12. Open decisions (defaults the implementer uses unless the user overrides)
1. **Cape Bojeador Lighthouse** is in Ilocos Norte, outside Pangasinan, and fails the coordinate CHECK. **Default: remove the spot and its tour.** Alternative: replace it with a real Pangasinan attraction the team can source.
2. **Integer surrogate keys + slug candidate keys.** Default: yes, with the API staying slug-based.
3. **Municipality statistics.** Resolved: `docs/DBA/data/` has sourced figures for all 48 towns. Still open: which `content_candidates.csv` rows to add (default: the team picks about 1–2 per district), and whether to keep or reword the draft taglines and district descriptions.
4. **Barangays.** Default: not modeled (see Section 4.2 for why).
5. **Syllabus fit.** Default: implement all Must + Should rows of Section 10. Trim if the course didn't cover a topic.
6. **Delete-account feature** (demonstrates CASCADE/SET NULL live in the app). Default: Should. Do it if time allows.
7. **Old v1 DB for side-by-side comparison.** Default: optional. Import `sql/legacy/` into `tara_pangasinan_v1` only for the presentation.

---

## 13. Presentation material outline

**UNF → 3NF walk** (use one real record, `hundred-islands` from `spots.json`):
1. **UNF:** `SPOT(id, title, location "Alaminos City", category, rating 4.8, reviews 4948, entrance "₱200 Adults / ₱100 Children", hours "Open Daily 7AM – 5PM", {activities}, {gallery}, {tips}, {stats(label, value)}, tour(name, price, badge, badge_color, includes[…]))`
2. **1NF:** remove repeating groups → `SPOT_ACTIVITY`, `SPOT_IMAGE`, `SPOT_TIP`, `TOUR_INCLUSION`; make values atomic → `SPOT_FEE(label, amount)`, open/close `TIME`, duration min/max.
3. **2NF:** in `SPOT_ACTIVITY(spot_id, activity_name, …)` and the `booking_addons(…, addon_name)` example, attributes that depend on only part of the key move out → `ACTIVITY`, `ADDON`.
4. **3NF:** `SPOT(…, municipality_name, district_no)` has a transitive dependency through the municipality → `MUNICIPALITY`, `DISTRICT`, `PROVINCE`. `TOUR(badge → badge_color)` → `TOUR_BADGE`. `category` → `CATEGORY`. Derived `rating`/`reviews` → a view.
5. **Justified snapshots:** booking prices and contacts (Section 4.2).

**Demo run-sheet (`06-DEMO-SCRIPT.md`)**
1. App: Home → Towns → 1st District → Bolinao → Patar Beach → write a review → save → book a tour.
2. phpMyAdmin as `tara_admin`: show the hierarchy tables, add a municipality fact, and try to delete Bolinao (FK error 1451).
3. Run the prepared queries from `03-QUERY-PACK.md` and compare against the expected results.
4. Security: log in as `tara_app` and `tara_report` and show denied operations; show `audit_log` rows from the demo booking/cancel.
5. Transactions: the two-tab lock demo.
6. Backup → restore → `verify.sql` all PASS.
