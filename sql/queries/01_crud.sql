-- ─────────────────────────────────────────────────────────────────────────────
-- Query pack 01 — CRUD
-- This is the first slice for the progress check (4 of the eventual full set
-- in handoff §6 / §9 Phase 6). Each demo that mutates data is wrapped in a
-- transaction and rolled back, so the pack can be re-run without changing
-- the seeded data. Real output for each query lives in docs/DBA/03-QUERY-PACK.md.
-- ─────────────────────────────────────────────────────────────────────────────

USE tara_pangasinan;

-- ── Q01: CREATE — insert a new tourist spot, then roll back ──────────────────
-- Concept: INSERT with a FK subquery lookup by slug; expected 1 row inserted,
-- then undone.
START TRANSACTION;
INSERT INTO tourist_spots
    (municipality_id, category_id, slug, name, short_desc, description, image, is_open_24h)
VALUES
    ((SELECT municipality_id FROM municipalities WHERE slug = 'mangatarem'),
     (SELECT category_id FROM categories WHERE name = 'Nature'),
     'demo-test-spot', 'Demo Test Spot', 'A temporary row for the CRUD demo.',
     'Inserted only to demonstrate CREATE, then rolled back.', 'assets/images/nature/demo.jpg', 0);
SELECT spot_id, slug, name FROM tourist_spots WHERE slug = 'demo-test-spot';
ROLLBACK;

-- ── Q02: READ — a municipality's full profile ─────────────────────────────────
-- Concept: multi-table READ with aggregated counts; expected 1 row.
SELECT
    m.name AS municipality,
    d.name AS district,
    m.lgu_type,
    (SELECT population FROM municipality_populations WHERE municipality_id = m.municipality_id AND census_year = 2024) AS population_2024,
    (SELECT COUNT(*) FROM tourist_spots ts WHERE ts.municipality_id = m.municipality_id) AS spot_count,
    (SELECT COUNT(*) FROM delicacies dl WHERE dl.municipality_id = m.municipality_id) AS delicacy_count,
    (SELECT COUNT(*) FROM festivals fe WHERE fe.municipality_id = m.municipality_id) AS festival_count
FROM municipalities m
JOIN districts d ON d.district_id = m.district_id
WHERE m.slug = 'bolinao';

-- ── Q03: UPDATE — change a spot's description, then roll back ────────────────
-- Concept: UPDATE with before/after SELECTs; expected 1 row changed, then undone.
START TRANSACTION;
SELECT spot_id, slug, short_desc FROM tourist_spots WHERE slug = 'patar-beach';
UPDATE tourist_spots SET short_desc = 'UPDATED FOR DEMO — golden sand beach.' WHERE slug = 'patar-beach';
SELECT spot_id, slug, short_desc FROM tourist_spots WHERE slug = 'patar-beach';
ROLLBACK;

-- ── Q04: DELETE — expected failure (FK RESTRICT) ──────────────────────────────
-- Concept: DELETE blocked by a child row; expected error 1451
-- (Cannot delete or update a parent row: a foreign key constraint fails).
-- Bolinao has tourist_spots rows, so deleting it must fail.
DELETE FROM municipalities WHERE slug = 'bolinao';
