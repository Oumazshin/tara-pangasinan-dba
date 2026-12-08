# 01 — Normalization: v1 Audit and the UNF → 3NF Walk

This document is the normalization half of the DBA redevelopment: what was wrong with the
v1 schema (`sql/legacy/schema.sql`, 14 tables), and the step-by-step walk from the
unnormalized `spots.json` record to the normalized v2 schema (29 tables, `sql/01_schema.sql`).
It answers the instructor's comment *"make sure it has proper normalization, 1NF to 3NF"*.

Every v1 table definition quoted below is copied verbatim from `sql/legacy/schema.sql`,
not paraphrased, so the problems are checkable against the real file.

---

## 1. Audit of the v1 schema

| # | Where in v1 | Problem | Concept | v2 fix |
|---|---|---|---|---|
| 1 | `tours.includes TEXT` holding `'["Local boat crew","Life vest",…]'` | Several values stored in one column (a JSON array in a text field) | **1NF** — multivalued attribute | `tour_inclusions` child table |
| 2 | `spots.entrance VARCHAR(150)` = `"₱200 Adults / ₱100 Children"`, `"₱30 – ₱50 per person"` | Several prices/ranges packed into one text cell; the DB can't answer "which spots are free?" or "cheapest fee" | **1NF** — atomicity | `spot_fees(fee_label, amount_min, amount_max)` |
| 3 | `spots.hours VARCHAR(150)` = `"Open Daily 7AM – 5PM"`, `"Open 24 hours"` | A time range stored as free text; can't query "open at 6 AM" | **1NF** — atomicity | `opening_time TIME`, `closing_time TIME`, `is_open_24h BOOLEAN`, `schedule_note` |
| 4 | `tours.duration VARCHAR(80)` = `"6–8 hours"` | A range stored as text | **1NF** — atomicity | `duration_hours_min`, `duration_hours_max` |
| 5 | `spots.location VARCHAR(150)` free text: `"Alaminos City"` (hundred-islands) vs `"Alaminos"` (pangasinan-longganisa); `"Ilocos Norte (Nearby)"` (cape-bojeador) | The same place spelled two different ways; no master list of places exists, so the "location" concept itself is missing | **Update anomaly / missing entity** | `provinces` → `districts` → `municipalities`, with FK columns |
| 6 | `tours.location VARCHAR(150)` repeats the spot's town as its own text column | A fact (the town) is copied instead of referenced | **Redundancy / 3NF** | `tours.municipality_id` FK + `tour_spots` junction |
| 7 | `tours.badge` → `tours.badge_color` (every `'Beach'` row has `badge_color = '#0284c7'`) | A non-key column (`badge_color`) depends on another non-key column (`badge`), not on the primary key | **3NF — transitive dependency** | `tour_badges(label, color_hex)`, referenced by `tours.badge_id` |
| 8 | `spots.category ENUM('Nature','Beach','Historical','Festival','Food')` | An ENUM can't carry attributes of its own (icon, description) and adding a category means an `ALTER TABLE` | Lookup-table design | `categories` table |
| 9 | `spot_activities.activity VARCHAR(150)` free text (`'Swimming'`, `'Photography'`, `'Food Tasting'` each typed many times across rows) | The same fact typed out repeatedly; a typo silently creates a "new" activity | Redundancy → should be **M:N** | `activities` + `spot_activities(spot_id, activity_id)` + `festival_activities` |
| 10 | `spot_stats(spot_id, label, value)`: every spot has a `'Location'` row, some also have `'Rating'`/`'Type'` | **EAV anti-pattern** — real columns stored as untyped label/value rows, and `'Location'`/`'Rating'` duplicate data that belongs to `spots.location` and `spots.rating` | Redundancy, untyped data | Real typed columns: `spot_type`, `year_established`, `best_time_to_visit`. `'Location'`/`'Rating'` rows are dropped — derivable |
| 11 | `spots.rating DECIMAL(2,1)` / `reviews_count INT`: `hundred-islands` is seeded with `reviews_count = 4948`, but `reviews` only ever has a handful of real rows for it | **Stored derived data has drifted from its source** — the two numbers can never be proven consistent | Derived attribute | Compute `AVG(rating)` / `COUNT(*)` in view `v_spot_cards`. Drop the columns |
| 12 | `tours.rating` / `tours.reviews_count` | Same pattern, and there isn't even a tour-review table to derive them from — the numbers are fabricated | Derived data without a source | Dropped in v2. A tour's rating, if shown, is derived from the reviews of the spots it visits (`v_tour_cards`) |
| 13 | Five `category = 'Food'` rows and five `category = 'Festival'` rows live inside `spots`, which also models beaches and waterfalls | Different kinds of entity forced into one table: festivals need a month, food needs no `hours`/`entrance` | **Entity identification** | `delicacies` and `festivals` as their own tables, each with a `municipality_id` FK |
| 14 | `bookings.tour_time VARCHAR(20)` checked only against a hardcoded PHP array `['6:00 AM','8:00 AM','1:00 PM']` | The domain of valid values is enforced by application code, not the database | Domain integrity | `time_slots` table + `bookings.slot_id` FK |
| 15 | `users.email VARCHAR(255) NOT NULL UNIQUE` **and** `INDEX idx_email (email)` | `UNIQUE` already creates an index on `email`; `idx_email` is a duplicate | Index tuning | `idx_email` dropped in v2; `UNIQUE` alone covers it |
| 16 | The only `CHECK` in the whole v1 schema is `reviews.rating BETWEEN 1 AND 5` | Weak domain integrity — nothing stops a negative price, a 0-adult booking, or an out-of-range coordinate | Constraints | Named `CHECK`s on every table that needs one (see `sql/01_schema.sql`) |
| 17 | `cape-bojeador` (a `spots` row) has `lat = 18.508`, which is in Ilocos Norte, outside Pangasinan | Nothing validates that a spot's coordinates are actually inside the province | Domain integrity | `CHECK` on coordinate bounds. The spot (and its tour) is removed in v2 — see handoff §12.1 |
| 18 | `sql/seed-spots.sql` was produced with a PowerShell `>` redirect and is UTF-16; a converted copy has mojibake (`₱` → `Γé▒`, `–` → `ΓÇô`) | Charset corruption from redirecting SQL through PowerShell | Charset/collation, backup hygiene | v2 seeds are generated straight from `data/spots.json` (clean UTF-8); backups always use `--result-file` |
| 19 | `config/database.php` connects as `root` with an empty password | No least privilege — the app account can do anything, including `DROP TABLE` | **Security** | `tara_app@localhost` with only the grants it needs (handoff §4.9) |
| 20 | `sql/` and `config/` had no `.htaccess`, so Apache could serve them directly | Data/credential exposure over HTTP | Security | `.htaccess` `Require all denied` added in Phase 0 |
| 21 | `config/database.php` was committed to git, though its own header comment claimed it was git-ignored — no `.gitignore` existed | Credentials in version control | Security | `.gitignore` + `config/database.example.php`, added in Phase 0 |
| 22 | No table records who changed what | No accountability | Auditing | `audit_log` + triggers (Phase 4) |
| 23 | v1 seeds use `NOW()` / `DATE_SUB(NOW(), …)` | Query results drift with the calendar, so "expected results" can't stay fixed | Reproducibility | v2 seeds use fixed literal timestamps only |
| 24 | `.htaccess` sent `Access-Control-Allow-Origin: *` | Unneeded for a same-origin app; widens the attack surface for no reason | Security hygiene | Removed when the root `.htaccess` is revisited in Phase 5 |

### 2NF check

2NF only matters for a table whose **primary key is composite**. v1 has exactly two such
tables:

- `saved_spots (user_id, spot_id, saved_at)` — the only non-key column, `saved_at`, depends
  on the *combination* of `user_id` and `spot_id` (the moment that specific user saved that
  specific spot), not on either column alone.
- `booking_addons (booking_id, addon_id, price_charged)` — `price_charged` is the price of
  that specific add-on *for that specific booking* (it's a locked-in snapshot), so it also
  depends on the whole key.

In both cases the non-key column depends on the whole key, so **v1 was already in 2NF** —
there is no 2NF violation to fix. To show what a 2NF violation *would* look like (useful for
the presentation), consider the hypothetical
`booking_addons(booking_id, addon_id, addon_name, price_charged)`: `addon_name` depends only
on `addon_id`, a **partial dependency** on part of the composite key — exactly the kind of
problem 2NF rules out. This is why `addons.name` lives in its own `addons` table in both v1
and v2, and is never duplicated into the junction row.

---

## 2. The UNF → 1NF → 2NF → 3NF walk

Worked through one real record, `hundred-islands`, as it exists today in `data/spots.json`.

### UNF — the record as it naturally arrives

```
SPOT(
  id: "hundred-islands",
  title: "Hundred Islands National Park",
  location: "Alaminos City",
  category: "Nature",
  rating: 4.8,
  reviews: 4948,
  entrance: "₱200 Adults / ₱100 Children",
  hours: "Open Daily 7AM – 5PM",
  activities: ["Island Hopping", "Snorkeling", "Kayaking", "Beach Picnic"],
  gallery: ["hundred-island-nature.jpg", "hundred-island-2.webp", "hundred-island-national-park.jpg"],
  tips: ["Best visited during the dry season…", "Bring reef-safe sunscreen…", "Wear water shoes…", "Hire a licensed local boatman…"],
  stats: [{label:"Islands", value:"124"}, {label:"Location", value:"Alaminos City"},
          {label:"Best Time", value:"Nov – May"}, {label:"Rating", value:"4.8 / 5.0"}],
  tour: { name: "Hundred Islands Day Tour", price: 1500, badge: "Beach", badge_color: "#0284c7",
          includes: ["Local boat crew", "Life vest", "Island hopping fees"] }
)
```

This single "row" has four repeating groups (`activities`, `gallery`, `tips`, `stats`) and
a nested one-to-one group (`tour`, itself holding a repeating group `includes`). It is not
even a valid relation yet — this is the shape **before** 1NF.

### UNF → 1NF: remove repeating groups, make every value atomic

Two separate problems, both fixed by 1NF:

**(a) Repeating groups become child tables**, one row per value, each carrying the parent key
back:
- `activities[]` → `SPOT_ACTIVITY(spot_id, activity_name)`
- `gallery[]` → `SPOT_IMAGE(spot_id, image_url)`
- `tips[]` → `SPOT_TIP(spot_id, tip)`
- `tour.includes[]` → `TOUR_INCLUSION(tour_id, item)`

**(b) Non-atomic single values are split into real atomic columns:**
- `entrance: "₱200 Adults / ₱100 Children"` → two rows in `SPOT_FEE(spot_id, fee_label, amount)`:
  `("Adult", 200)`, `("Child", 100)`.
- `hours: "Open Daily 7AM – 5PM"` → `opening_time = 07:00`, `closing_time = 17:00` (and, for a
  record like `"Open 24 hours"`, `is_open_24h = 1` instead of a time range at all).
- `tour.duration: "6–8 hours"` (seen on other tours, e.g. the Bolinao combo tour) →
  `duration_hours_min = 6`, `duration_hours_max = 8`.

After this step every table has a single-valued, atomic cell at every row/column
intersection — the definition of 1NF — but `SPOT_ACTIVITY` has no key of its own yet beyond
`(spot_id, activity_name)`, and the `stats` array is still just label/value pairs sitting
inside the `spots` row conceptually (handled next).

### 1NF → 2NF: remove partial dependencies on a composite key

2NF only bites where a table's primary key is composite. Two tables created in the 1NF step
qualify:

- `SPOT_ACTIVITY(spot_id, activity_name, …)` — if this table also stored attributes of the
  *activity itself* (an icon, say), that attribute would depend only on `activity_name`, not
  on the full `(spot_id, activity_name)` key: a partial dependency. The fix is to split the
  activity's own attributes into their own entity: `ACTIVITY(activity_id, name, slug)`, and
  make `SPOT_ACTIVITY` a pure junction `(spot_id, activity_id)`. The same reasoning applies to
  `booking_addons` in the audit's 2NF check above — `addon_name` would partially depend on
  `addon_id` alone, so `ADDON(addon_id, name, price)` must be its own table and the junction
  carries only the FK plus the booking-time snapshot `price_charged`.
- The `stats` array is the second case: `{label:"Location", value:"Alaminos City"}` repeats a
  fact that belongs on the spot row itself (and in the new `municipalities` table after 3NF),
  and `{label:"Rating", value:"4.8/5.0"}` repeats the (already suspect) `rating` column. These
  rows don't survive normalization at all — see "derived attribute" below. The ones that *do*
  carry real, non-derivable information (`Islands: "124"`, `Best Time: "Nov – May"`) become
  real typed columns: `tourist_spots.spot_type` / a free-text fold into `description`, and
  `tourist_spots.best_time_to_visit`.

Result after 2NF: `ACTIVITY(activity_id, name, slug)`, `SPOT_ACTIVITY(spot_id, activity_id)`,
and no table has a column that depends on only part of a composite key.

### 2NF → 3NF: remove transitive dependencies on non-key columns

Two transitive dependencies remain, both non-key column depending on another non-key column:

- `SPOT(…, location: "Alaminos City")` — but `location` isn't atomic either: Alaminos City
  belongs to the 1st legislative district, which belongs to Pangasinan province. If a
  `district_no` column were added directly to `SPOT`, it would depend on `location`, not on
  `spot_id` — transitive. The fix is the hierarchy itself:
  `MUNICIPALITY(municipality_id, name, district_id)` → `DISTRICT(district_id, name, province_id)`
  → `PROVINCE(province_id, name)`, and `SPOT` holds only `municipality_id`. (This is also why
  v2's `municipalities` table does **not** store `province_id` directly — that would itself be
  transitive through `district_id`, per handoff §4.2.)
- `TOUR(…, badge: "Beach", badge_color: "#0284c7")` — `badge_color` depends on `badge`
  (every `"Beach"` tour has the same color), not on `tour_id`. Fix: `TOUR_BADGE(badge_id,
  label, color_hex)`, and `TOUR` keeps only `badge_id`.
- `SPOT(…, category: "Nature")` — fine as a bare value, but the moment a category needs its
  own attributes (an icon, a description — which v2 does add), those attributes would depend
  on `category`, not on `spot_id`. Fix: `CATEGORY(category_id, name, icon, description)`.
- `SPOT(…, rating: 4.8, reviews: 4948)` — these aren't even transitively dependent on another
  non-key column; they're **derived** from rows in a different table (`REVIEW`) and had
  already drifted from that source in the live data (audit finding #11). A derived value
  isn't stored at all in 3NF-and-beyond design; it's computed with `AVG()`/`COUNT()` in the
  view `v_spot_cards` every time it's read, so it can never drift again.

### The result

```
PROVINCE(province_id, name, region, capital_municipality_id)
DISTRICT(district_id, province_id, district_no, name)
MUNICIPALITY(municipality_id, district_id, name, slug, lgu_type, …)
CATEGORY(category_id, name, icon, description)
TOURIST_SPOT(spot_id, municipality_id, category_id, name, slug, opening_time, closing_time,
             is_open_24h, spot_type, best_time_to_visit, …)
SPOT_FEE(fee_id, spot_id, fee_label, amount_min, amount_max)
SPOT_IMAGE(image_id, spot_id, image_url)
SPOT_TIP(tip_id, spot_id, tip)
ACTIVITY(activity_id, name, slug)
SPOT_ACTIVITY(spot_id, activity_id)
TOUR_BADGE(badge_id, label, color_hex)
TOUR(tour_id, municipality_id, badge_id, name, duration_hours_min, duration_hours_max, price_per_guest, …)
TOUR_INCLUSION(inclusion_id, tour_id, item)
```

Every column now depends on its table's whole primary key and nothing but that key — the
definition of 3NF — and every fact (a place, an activity, a badge color, a rating) is stored
in exactly one place.

### Justified exceptions: snapshot columns are not a 3NF violation

`bookings.unit_price`, `bookings.discount`, `bookings.total`, `bookings.contact_name/email/phone`,
and `booking_addons.price_charged` all look at first glance like they duplicate data that
already lives in `tours.price_per_guest`, `addons.price`, or `users`. They are **kept** in v2,
and this is *not* a normalization violation, because normalization is about functional
dependency **right now** — and today's `tours.price_per_guest` does not determine what a
booking made last month charged. A booking row records a historical fact (what the guest was
actually charged, under what contact details, at that moment); if the tour's price changes
next week, every past booking must stay exactly as it was. That is a business requirement for
an auditable, immutable record, not a repeated fact — so it is deliberately kept outside the
normal-form argument.

---

## 3. Every v2 table traced back to a reason

| v2 table | Why it exists (finding # or hierarchy requirement) |
|---|---|
| `provinces`, `districts`, `municipalities` | Finding #5 — missing location entity; instructor requirement #4 (province → district → municipality hierarchy) |
| `municipality_populations` | §4.2 — a repeating group (population per census year) kept out of `municipalities` |
| `categories` | Finding #8 |
| `tourist_spots` | Core entity; absorbs findings #2, #3, #10, #11, #17 |
| `spot_fees` | Finding #2 |
| `spot_images`, `spot_tips` | 1NF repeating groups from `spots.json` |
| `activities`, `spot_activities`, `festival_activities` | Finding #9 |
| `delicacies`, `festivals` | Finding #13; instructor requirement #4 |
| `users` | Carried over from v1, finding #15 fixed |
| `reviews` | Carried over; source of truth for finding #11's derived rating |
| `saved_spots` | Carried over (already 2NF, see §1 above) |
| `tour_badges` | Finding #7 |
| `tours` | Core entity; absorbs findings #4, #6, #12 |
| `tour_spots`, `tour_inclusions` | Finding #1; §4.1 hierarchy (`tour_spots` links a tour to the spots it visits) |
| `time_slots` | Finding #14 |
| `addons`, `promos` | Carried over from v1 |
| `bookings`, `booking_addons` | Carried over; snapshot columns justified in §2 above |
| `contact_messages` | Carried over from v1 |
| `audit_log` | Finding #22 |
| `login_attempts` | Should-level addition (handoff §4.3), supports login throttling |

**Table count:** v1 = 14 → v2 = 29 (28 without the optional `login_attempts`).
