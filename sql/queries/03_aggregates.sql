-- ─────────────────────────────────────────────────────────────────────────────
-- Query pack 03 — Aggregates
-- First slice for the progress check (3 of the eventual full set).
-- ─────────────────────────────────────────────────────────────────────────────

USE tara_pangasinan;

-- ── Q08: counts per district ──────────────────────────────────────────────────
-- Concept: GROUP BY with multiple aggregates across a JOIN; expected 6 rows
-- (one per district), ordered by district_no.
SELECT
    d.district_no,
    d.name AS district,
    COUNT(DISTINCT m.municipality_id) AS municipalities,
    COUNT(DISTINCT ts.spot_id) AS spots,
    COUNT(DISTINCT dl.delicacy_id) AS delicacies,
    COUNT(DISTINCT fe.festival_id) AS festivals
FROM districts d
JOIN municipalities m ON m.district_id = d.district_id
LEFT JOIN tourist_spots ts ON ts.municipality_id = m.municipality_id
LEFT JOIN delicacies dl ON dl.municipality_id = m.municipality_id
LEFT JOIN festivals fe ON fe.municipality_id = m.municipality_id
GROUP BY d.district_id, d.district_no, d.name
ORDER BY d.district_no;

-- ── Q09: HAVING — towns with 2 or more spots ──────────────────────────────────
-- Concept: GROUP BY + HAVING filters on the aggregate, not the raw row;
-- expected 2 rows: Bolinao (5 spots) and Lingayen (2 spots) are the only
-- towns with 2+ tourist_spots rows in the current 14-spot seed.
SELECT m.name, COUNT(*) AS spot_count
FROM municipalities m
JOIN tourist_spots ts ON ts.municipality_id = m.municipality_id
GROUP BY m.municipality_id, m.name
HAVING COUNT(*) >= 2
ORDER BY spot_count DESC;

-- ── Q10: province population totals per census year ─────────────────────────
-- Concept: SUM() derives the province total from the towns (3NF — the total
-- is never stored). Expected exactly 2,956,726 / 3,163,190 / 3,188,540,
-- matching docs/DBA/data/README.md.
SELECT census_year, SUM(population) AS province_total
FROM municipality_populations
GROUP BY census_year
ORDER BY census_year;
