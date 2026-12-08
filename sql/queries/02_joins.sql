-- ─────────────────────────────────────────────────────────────────────────────
-- Query pack 02 — Joins
-- First slice for the progress check (3 of the eventual full set).
-- ─────────────────────────────────────────────────────────────────────────────

USE tara_pangasinan;

-- ── Q05: breadcrumb — spot → municipality → district → province ──────────────
-- Concept: 4-table INNER JOIN chain; expected 1 row.
SELECT
    p.name AS province,
    d.name AS district,
    m.name AS municipality,
    ts.name AS spot
FROM tourist_spots ts
JOIN municipalities m ON m.municipality_id = ts.municipality_id
JOIN districts d ON d.district_id = m.district_id
JOIN provinces p ON p.province_id = d.province_id
WHERE ts.slug = 'patar-beach';

-- ── Q06: INNER vs LEFT JOIN — municipalities with no tourist spot ────────────
-- Concept: LEFT JOIN ... IS NULL finds "no match" rows an INNER JOIN would
-- hide entirely; expected 39 of 48 municipalities (only 9 have a tourist_spots
-- row with the current 14-spot seed).
SELECT m.name, m.slug
FROM municipalities m
LEFT JOIN tourist_spots ts ON ts.municipality_id = m.municipality_id
WHERE ts.spot_id IS NULL
ORDER BY m.name;

-- ── Q07: tours with their stops in order ──────────────────────────────────────
-- Concept: JOIN against a child table ordered by its own sort column;
-- expected one row per (tour, stop) pair, 16 rows total (14 single-stop +
-- 2 two-stop combo tours).
SELECT t.name AS tour, tsp.stop_order, sp.name AS spot
FROM tours t
JOIN tour_spots tsp ON tsp.tour_id = t.tour_id
JOIN tourist_spots sp ON sp.spot_id = tsp.spot_id
ORDER BY t.name, tsp.stop_order;
