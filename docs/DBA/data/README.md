# Pangasinan reference dataset (for the DBA v2 seeds)

Built 2026-12-09 from public sources. These files feed `sql/02_seed_reference.sql` (geography) and optionally `sql/03_seed_catalog.sql` (new content). They are **inputs for the seed generator**, not tables. The CSV-to-table mapping is at the bottom.

## Files

| File | Rows | What it holds |
|---|---|---|
| `districts.csv` | 6 | `district_no`, `name`, `description` (draft wording) |
| `municipalities.csv` | 48 | `slug`, `name`, `district_no`, `lgu_type`, `is_capital`, `income_class`, `area_km2`, `barangay_count`, `zip_code`, `lat`, `lng`, `tagline` (draft wording), `source_url` |
| `municipality_populations.csv` | 144 | `municipality_slug`, `census_year` (2015 / 2020 / 2024), `population`, `source` |
| `content_candidates.csv` | 126 | Spots, delicacies and festivals named on each town's Wikipedia page: `kind`, `name`, `suggested_category_or_type`, `schedule_or_note`, `in_current_data`, `verification`, `source_url`. 110 rows are new; 16 are already in `data/spots.json` |

All files are UTF-8 (no BOM), comma-separated, with values containing commas quoted (RFC 4180).

**Province row** (not a CSV; it's a single row): name `Pangasinan`, region `Region I (Ilocos Region)`, capital `lingayen`. Province totals are **not stored**. They are derived with `SUM()` over the municipalities (3NF), and the derived values must equal the published figures below.

## Sources

| Data | Source |
|---|---|
| District membership, LGU type, capital | Wikipedia, "Legislative districts of Pangasinan" and "Pangasinan" (20th Congress composition) |
| Population 2015 & 2020, land area, barangay count | PhilAtlas, Pangasinan province page (figures credited to PSA; area is the PSA 2013 figure). Read in full. |
| Population 2024 | Each town's Wikipedia infobox ("2024 census", PSA POPCEN). Matches Wikipedia's province-wide table for all 48 towns. |
| Income class, ZIP code, coordinates | Each town's Wikipedia infobox (the URL is in `source_url`) |
| Taglines, content candidates | Paraphrased from each town's Wikipedia article; no sentences copied |

## Verification (all passed)

The build script reproduces each published total from the 48 town rows:

| Check | Result |
|---|---|
| 48 LGUs; towns per district 10 / 8 / 6 / 5 / 9 / 10; 4 cities | ✔ |
| Σ population 2015 = **2,956,726** (PhilAtlas province total) | ✔ |
| Σ population 2020 = **3,163,190** (PhilAtlas province total) | ✔ |
| Σ population 2024 = **3,188,540** (Wikipedia province infobox) | ✔ |
| Σ land area = **5,450.59 km²** | ✔ |
| Σ barangays = **1,364** | ✔ |
| 48 distinct ZIP codes (2400–2447), so `UNIQUE(zip_code)` holds | ✔ |
| Every coordinate inside the planned CHECK bounds (lat 15–17, lng 119.5–121) | ✔ |

These totals are good **expected results** for the query pack: a query that recomputes them from the DB must return exactly these numbers.

## How conflicts were resolved

- **Land area and barangay count:** PhilAtlas is used for every town, so all 48 rows share one basis. Some Wikipedia infoboxes disagree:
  - Area: Dagupan 44.47, Mapandan 30.00, Mangaldan 48.47, Binalonan 47.57, Santo Tomas 12.99 and Urdaneta 100.26 km².
  - Barangays: Anda 21, Asingan 18, Balungao 21, Alcala 16. San Carlos' body text says 87.
  - Several article bodies also give hectare figures that don't match their own infobox (Bani, Dasol, Bayambang, Alcala, Bautista, Pozorrubio).
- **Income class:** the infoboxes don't state the year or basis. LGU income classes were re-done nationally recently, so **check these against DOF-BLGF before presenting them as current.** For San Jacinto, the article's lead says 3rd class and its infobox says 1st; the infobox value is used.
- **Coordinates:** these are town centers, not tourist spots. Bugallon, Balungao, San Fabian, Binalonan, Calasiao, Malasiqui, Pozorrubio, Sison and Villasis are only given to 2 decimals on their pages (≈1 km). That's fine for map pins.
- **Wording:** `districts.csv` descriptions and `municipalities.csv` taglines are short drafts written for this project, so edit them freely.

## Content candidates — read before using

- `verification = page-text`: the name was read on the actual article text.
- `verification = summary-only (verify)`: the item came only from an automated summary of a long page (14 rows: San Carlos, Burgos, Dasol, Urdaneta's festival, Lingayen's delicacies/festivals). Confirm it before seeding. The San Carlos article also carries a maintenance tag warning that parts may be machine-generated.
- **Deliberately excluded:** private resorts and malls, infrastructure (bridges, town halls, markets, auditoriums), raw crops/produce, and brand names. "Bonuan Beach" appears on the Binmaley page but Bonuan is a Dagupan area, so it was left out pending a check.
- Many festivals have no month on their source page (`month not stated`). Seed `month_start = NULL` with a `schedule_note`; the schema allows it.
- Candidates have **no descriptions or images yet**. Adding one means writing a short original description and finding a photo you're allowed to use.
- 8 towns have no candidates at all: Anda (beyond Tondol, already in the data), Basista, Infanta, Laoac, San Fabian, Santa Maria, Umingan, Urbiztondo. That's fine: those towns still show their facts, and `LEFT JOIN … IS NULL` queries show them as content gaps.
- `suggested_category_or_type` uses **Religious** for churches and shrines. Either add a `Religious` category or map those rows to `Historical`.

## CSV → table mapping (for the seed generator)

| CSV | Target |
|---|---|
| `districts.csv` | `districts` (`province_id` = the single Pangasinan row) |
| `municipalities.csv` | `municipalities`, looking up `district_id` by `district_no`. `is_capital = 1` is **not a column**: use it to `UPDATE provinces SET capital_municipality_id = …` after inserting. `source_url` goes to the data dictionary, not the table. |
| `municipality_populations.csv` | `municipality_populations` (look up `municipality_id` by slug) |
| `content_candidates.csv` (`kind = spot / delicacy / festival`, `in_current_data = no`, rows the team approves) | `tourist_spots` / `delicacies` / `festivals`, once a description and image exist |
