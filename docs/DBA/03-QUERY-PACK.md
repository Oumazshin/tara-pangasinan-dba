# 03 — Query Pack (progress-check slice)

Ten queries from `sql/queries/01_crud.sql`, `02_joins.sql` and `03_aggregates.sql`,
covering CRUD, joins and aggregates per the instructor's comment #3
("make sure it can handle different queries, especially CRUD"). Every result
below is the **real output** of running the query against the seeded v2
database (MariaDB 10.4.32, `mysql --table`), never typed by hand. The full
pack (subqueries, window functions, views/routines, transactions, security,
performance — handoff §6) follows in a later session, per the phased plan.

To reproduce: build `00_database.sql` → `01_schema.sql` → `02_seed_reference.sql`
→ `03_seed_catalog.sql` → `04_seed_tours.sql` → `05_seed_demo.sql`, then run
each file in `sql/queries/` with
`mysql --default-character-set=utf8mb4 -u root tara_pangasinan --table -e "source <path>"`.

---

## CRUD (`sql/queries/01_crud.sql`)

### Q01 — CREATE: insert a tourist spot, then roll back
**Concept:** INSERT with FK lookups by slug (surrogate key, candidate key in action).
Wrapped in `START TRANSACTION … ROLLBACK` so running the pack never changes seeded data.

```
+---------+----------------+----------------+
| spot_id | slug           | name           |
+---------+----------------+----------------+
|      15 | demo-test-spot | Demo Test Spot |
+---------+----------------+----------------+
```

### Q02 — READ: a municipality's full profile
**Concept:** correlated subqueries pulling counts from four child tables into one row.

```
+--------------+--------------+--------------+------------------+------------+----------------+----------------+
| municipality | district     | lgu_type     | population_2024  | spot_count | delicacy_count | festival_count |
+--------------+--------------+--------------+------------------+------------+----------------+----------------+
| Bolinao      | 1st District | Municipality |            84658 |          5 |              0 |              0 |
+--------------+--------------+--------------+------------------+------------+----------------+----------------+
```

### Q03 — UPDATE: change a spot's description, then roll back
**Concept:** before/after SELECTs around the UPDATE, inside a rolled-back transaction.

```
-- before
+---------+-------------+------------------------------------------------------------------------------------+
| spot_id | slug        | short_desc                                                                          |
+---------+-------------+------------------------------------------------------------------------------------+
|       7 | patar-beach | Famous golden sand beach renowned for its stunning sunsets and clear blue waters.  |
+---------+-------------+------------------------------------------------------------------------------------+

-- after
+---------+-------------+----------------------------------------+
| spot_id | slug        | short_desc                              |
+---------+-------------+----------------------------------------+
|       7 | patar-beach | UPDATED FOR DEMO — golden sand beach.   |
+---------+-------------+----------------------------------------+
```

### Q04 — DELETE: expected failure (FK `RESTRICT`)
**Concept:** `tourist_spots.municipality_id` is `ON DELETE RESTRICT` — a municipality
with spots cannot be deleted. This is the live error, not a description of it:

```
ERROR 1451 (23000) at line 51 in file: '...\sql\queries\01_crud.sql':
Cannot delete or update a parent row: a foreign key constraint fails
(`tara_pangasinan`.`tourist_spots`, CONSTRAINT `fk_tourist_spots_municipality`
FOREIGN KEY (`municipality_id`) REFERENCES `municipalities` (`municipality_id`))
```

---

## Joins (`sql/queries/02_joins.sql`)

### Q05 — Breadcrumb: spot → municipality → district → province
**Concept:** a 4-table INNER JOIN chain walking the full geography hierarchy
(instructor's comment #4).

```
+------------+--------------+--------------+-------------+
| province   | district     | municipality | spot        |
+------------+--------------+--------------+-------------+
| Pangasinan | 1st District | Bolinao      | Patar Beach |
+------------+--------------+--------------+-------------+
```

### Q06 — INNER vs LEFT JOIN: municipalities with no tourist spot
**Concept:** `LEFT JOIN … WHERE child.id IS NULL` surfaces "no match" rows that
an INNER JOIN would silently drop. **39 of 48** municipalities have no
`tourist_spots` row with the current 14-spot seed (full list below —
alphabetical, matches the handoff's predicted count exactly):

```
+-----------------+-----------------+
| name            | slug            |
+-----------------+-----------------+
| Agno            | agno            |
| Aguilar         | aguilar         |
| Alcala          | alcala          |
| Asingan         | asingan         |
| Balungao        | balungao        |
| Bani            | bani            |
| Basista         | basista         |
| Bautista        | bautista        |
| Bayambang       | bayambang       |
| Binalonan       | binalonan       |
| Binmaley        | binmaley        |
| Bugallon        | bugallon        |
| Calasiao        | calasiao        |
| Dagupan City    | dagupan-city    |
| Infanta         | infanta         |
| Labrador        | labrador        |
| Laoac           | laoac           |
| Mabini          | mabini          |
| Malasiqui       | malasiqui       |
| Mangaldan       | mangaldan       |
| Mangatarem      | mangatarem      |
| Mapandan        | mapandan        |
| Pozorrubio      | pozorrubio      |
| Rosales         | rosales         |
| San Carlos City | san-carlos-city |
| San Fabian      | san-fabian      |
| San Jacinto     | san-jacinto     |
| San Manuel      | san-manuel      |
| San Nicolas     | san-nicolas     |
| San Quintin     | san-quintin     |
| Santa Barbara   | santa-barbara   |
| Santa Maria     | santa-maria     |
| Santo Tomas     | santo-tomas     |
| Sison           | sison           |
| Sual            | sual            |
| Umingan         | umingan         |
| Urbiztondo      | urbiztondo      |
| Urdaneta City   | urdaneta-city   |
| Villasis        | villasis        |
+-----------------+-----------------+
39 rows
```

### Q07 — Tours with their stops in order
**Concept:** JOIN against a child table (`tour_spots`) ordered by its own
`stop_order` column — 16 rows for 24 tours (14 single-stop + the 2 two-stop
combo tours; the other 10 tours are festival/food tours with no spot stops).

```
+---------------------------------------+------------+-------------------------------+
| tour                                  | stop_order | spot                          |
+---------------------------------------+------------+-------------------------------+
| Bolinao Church Heritage Walk          |          1 | St. James the Great Parish    |
| Bolinao Falls Adventure               |          1 | Bolinao Falls                 |
| Cabongaoan Beach & Death Pool Tour    |          1 | Cabongaoan Beach              |
| Cape Bolinao Lighthouse Trek          |          1 | Cape Bolinao Lighthouse       |
| Enchanted Cave & Falls Combo          |          1 | Enchanted Cave                |
| Enchanted Cave & Falls Combo          |          2 | Bolinao Falls                 |
| Hundred Islands Boat Tour             |          1 | Hundred Islands National Park |
| Lingayen Capitol & Gulf Heritage Tour |          1 | Pangasinan Provincial Capitol |
| Lingayen Capitol & Gulf Heritage Tour |          2 | Lingayen Gulf Beach           |
| Lingayen Gulf Sunrise Tour            |          1 | Lingayen Gulf Beach           |
| Manaoag Heritage Pilgrimage           |          1 | Manaoag Church                |
| Patar Beach Sunset Experience         |          1 | Patar Beach                   |
| Sky Plaza & Cristo Rey Trek           |          1 | Sky Plaza                     |
| Tambobong Island Hopping Tour         |          1 | Tambobong Beach               |
| Tayug Sunflower Eco Park Tour         |          1 | Tayug Sunflower Eco Park      |
| Tondol White Sandbar Experience       |          1 | Tondol White Sand Beach       |
+---------------------------------------+------------+-------------------------------+
```

---

## Aggregates (`sql/queries/03_aggregates.sql`)

### Q08 — Counts per district
**Concept:** `GROUP BY` with multiple `COUNT(DISTINCT …)` aggregates across three
LEFT-joined child tables.

```
+-------------+--------------+----------------+-------+------------+-----------+
| district_no | district     | municipalities | spots | delicacies | festivals |
+-------------+--------------+----------------+-------+------------+-----------+
|           1 | 1st District |             10 |     9 |          1 |         0 |
|           2 | 2nd District |              8 |     2 |          0 |         2 |
|           3 | 3rd District |              6 |     0 |          1 |         1 |
|           4 | 4th District |              5 |     1 |          2 |         1 |
|           5 | 5th District |              9 |     0 |          1 |         1 |
|           6 | 6th District |             10 |     2 |          0 |         0 |
+-------------+--------------+----------------+-------+------------+-----------+
```

Note: the "spots" column here counts spot *rows* per municipality's district,
not `COUNT(DISTINCT spot_id)` across a fan-out from multiple LEFT JOINs in the
same query — see the query's `COUNT(DISTINCT ts.spot_id)` for how the fan-out
from joining `delicacies`/`festivals` in parallel is kept from inflating it.

### Q09 — `HAVING`: towns with 2 or more tourist spots
**Concept:** `HAVING` filters on the aggregated value, not the raw row — exactly
2 towns clear that bar with the current 14-spot seed.

```
+----------+------------+
| name     | spot_count |
+----------+------------+
| Bolinao  |          5 |
| Lingayen |          2 |
+----------+------------+
```

### Q10 — Province population totals per census year
**Concept:** the province's population is never stored (3NF, handoff §4.2); it
is always `SUM()`'d from the 48 municipality rows. These three numbers are
exactly the published PhilAtlas/PSA figures in `docs/DBA/data/README.md`.

```
+-------------+-----------------+
| census_year | province_total  |
+-------------+-----------------+
|        2015 |         2956726 |
|        2020 |         3163190 |
|        2024 |         3188540 |
+-------------+-----------------+
```

---

## `sql/tests/verify.sql` — all 23 checks

Run the same way, against the fully-seeded database:

```
provinces row count                  PASS
districts row count                  PASS
municipalities row count             PASS
municipality_populations row count   PASS
categories row count                 PASS
tourist_spots row count              PASS
delicacies row count                 PASS
festivals row count                  PASS
tours row count                      PASS
users row count                      PASS
bookings row count                   PASS
ZIP codes all distinct (48)          PASS
SUM land_area_km2 = 5450.59          PASS
SUM barangay_count = 1364            PASS
SUM population 2015 = 2956726        PASS
SUM population 2020 = 3163190        PASS
SUM population 2024 = 3188540        PASS
Every coordinate inside bounds       PASS
No orphan municipalities.district_id PASS
No orphan tourist_spots.municipality_id PASS
No orphan tourist_spots.category_id  PASS
No orphan reviews.spot_id            PASS
No orphan reviews.user_id            PASS
No orphan bookings.tour_id           PASS
No orphan tour_spots.spot_id         PASS
No orphan festivals.featured_delicacy_id PASS
Every spot has >= 1 image            PASS
No mojibake in tourist_spots text    PASS
No mojibake in delicacies/festivals text PASS
Bookings: cancelled_at matches status PASS
```
