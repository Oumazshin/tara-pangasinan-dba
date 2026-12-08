-- ─────────────────────────────────────────────────────────────────────────────
-- Tara Pangasinan — Tours Seed
-- Source: the `tours` INSERTs in sql/legacy/seed-lookups.sql (25 rows).
-- cape-bojeador is dropped here too: its spot is outside Pangasinan and was
-- dropped in 03_seed_catalog.sql (handoff §12.1). 25 - 1 = 24 tours.
-- ─────────────────────────────────────────────────────────────────────────────

USE tara_pangasinan;

-- ─── Tours ──────────────────────────────────────────────────────────────────
-- location → municipality_id; "6–8 hours" → duration_hours_min/max;
-- badge/badge_color → badge_id (tour_badges seeded in 02_seed_reference.sql).
-- rating/reviews_count are dropped (handoff finding #12 — fabricated, no
-- source table existed in v1).
INSERT INTO tours
    (municipality_id, badge_id, slug, name, duration_hours_min, duration_hours_max,
     price_per_guest, image, meeting_point)
VALUES
    ((SELECT municipality_id FROM municipalities WHERE slug = 'alaminos-city'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Most Popular'),
     'hundred-islands', 'Hundred Islands Boat Tour', 6.0, 8.0, 1200.00,
     'assets/images/spots/hundred-islands.png', 'Alaminos City Pier'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'bolinao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Beach'),
     'patar-beach', 'Patar Beach Sunset Experience', 4.0, 5.0, 800.00,
     'assets/images/spots/patar-beach.png', 'Patar Beach Entrance'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'bolinao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Adventure'),
     'enchanted-cave', 'Enchanted Cave & Falls Combo', 5.0, 6.0, 1500.00,
     'assets/images/spots/enchanted-cave.png', 'Bolinao Town Hall'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'bolinao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Historical'),
     'cape-bolinao', 'Cape Bolinao Lighthouse Trek', 3.0, 4.0, 700.00,
     'assets/images/spots/cape-bolinao.png', 'Cape Bolinao Lighthouse Gate'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'lingayen'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Scenic'),
     'lingayen-gulf', 'Lingayen Gulf Sunrise Tour', 2.0, 3.0, 500.00,
     'assets/images/spots/lingayen-gulf.png', 'Lingayen Beach Boulevard'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'manaoag'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Pilgrimage'),
     'manaoag-church', 'Manaoag Heritage Pilgrimage', 3.0, 4.0, 400.00,
     'assets/images/spots/manaoag-church.png', 'Manaoag Church Main Gate'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'bolinao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Nature'),
     'bolinao-falls', 'Bolinao Falls Adventure', 3.0, 4.0, 600.00,
     'assets/images/nature/bolinao-falls-1.jpg', 'Bolinao Town Entrance'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'dagupan-city'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Festival'),
     'bangus-festival', 'Dagupan Bangus Festival Tour', 4.0, 5.0, 550.00,
     'assets/images/festivals/bangus-festival.jpg', 'Dagupan City Hall Plaza'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'burgos'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Beach'),
     'cabongaoan-beach', 'Cabongaoan Beach & Death Pool Tour', 3.0, 5.0, 450.00,
     'assets/images/beaches/cabongaoan-beach.jpg', 'Burgos Municipal Hall'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'anda'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Beach'),
     'tondol-beach', 'Tondol White Sandbar Experience', 3.0, 4.0, 400.00,
     'assets/images/beaches/tondol-whitesand.jpg', 'Tondol Beach Entrance'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'dasol'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Beach'),
     'tambobong-beach', 'Tambobong Island Hopping Tour', 4.0, 5.0, 650.00,
     'assets/images/beaches/tambobong-beach.jpg', 'Dasol Port'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'natividad'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Adventure'),
     'sky-plaza', 'Sky Plaza & Cristo Rey Trek', 4.0, 6.0, 550.00,
     'assets/images/nature/sky-plaza.jpg', 'Sky Plaza Natividad Gate'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'tayug'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Nature'),
     'tayug-sunflower', 'Tayug Sunflower Eco Park Tour', 2.0, 3.0, 350.00,
     'assets/images/nature/tayug.webp', 'Tayug Town Plaza'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'bolinao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Historical'),
     'saint-james-bolinao', 'Bolinao Church Heritage Walk', 2.0, 3.0, 350.00,
     'assets/images/historical/saint-james-bolinao-church-2.jpg', 'Bolinao Church Front Gate'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'lingayen'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Historical'),
     'pangasinan-capitol', 'Lingayen Capitol & Gulf Heritage Tour', 3.0, 4.0, 400.00,
     'assets/images/historical/pangasinan-provincial-capitol.jpg', 'Pangasinan Capitol Main Entrance'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'lingayen'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Festival'),
     'pista-y-dayat', "Pista'y Dayat Festival Experience", 5.0, 7.0, 600.00,
     'assets/images/festivals/pista-y-dayat-festival.jpeg', 'Lingayen Beach Boulevard'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'lingayen'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Festival'),
     'bagoong-festival', 'Lingayen Bagoong Festival Tour', 4.0, 5.0, 500.00,
     'assets/images/festivals/bagoong-festival.jpg', 'Lingayen Town Plaza'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'calasiao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Festival'),
     'puto-festival', 'Calasiao Puto Festival Tour', 3.0, 4.0, 400.00,
     'assets/images/festivals/puto-festival.jpg', 'Calasiao Church'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'alaminos-city'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Food'),
     'pangasinan-longganisa', 'Alaminos Food Heritage Tour', 2.0, 3.0, 300.00,
     'assets/images/delicacies/longganisa-pangasinan.jpg', 'Alaminos Public Market'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'dagupan-city'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Food'),
     'pigar-pigar', 'Dagupan Street Food Night Tour', 2.0, 3.0, 350.00,
     'assets/images/delicacies/pigar-pigar.jpg', 'Galvan Street, Dagupan'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'calasiao'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Food'),
     'puto-calasiao', 'Calasiao Puto & Delicacies Tour', 2.0, 3.0, 300.00,
     'assets/images/delicacies/puto-calasio.jfif', 'Calasiao Church Grounds'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'villasis'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Food'),
     'tupig', 'Pangasinan Rice Cake Trail', 2.0, 3.0, 300.00,
     'assets/images/delicacies/tupig.jfif', 'Villasis Public Market'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'dagupan-city'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Food'),
     'pangasinan-bangus', 'Dagupan Bangus & Seafood Tour', 3.0, 4.0, 450.00,
     'assets/images/delicacies/bangus-pangasinan.jpg', 'Dagupan City Fish Port'),

    ((SELECT municipality_id FROM municipalities WHERE slug = 'villasis'),
     (SELECT badge_id FROM tour_badges WHERE label = 'Festival'),
     'talong-festival', 'Villasis Talong Festival Tour', 4.0, 5.0, 450.00,
     'assets/images/festivals/talong-festival.jpg', 'Villasis Town Plaza');

-- ─── Tour spots (handoff §5.3) ─────────────────────────────────────────────
-- A tour whose slug equals a spot slug visits that spot as stop 1. The two
-- combo tours visit a second spot. Festival/food tours have no stops at all
-- (the municipality_id on the tour itself is where they happen).
INSERT INTO tour_spots (tour_id, spot_id, stop_order) VALUES
    ((SELECT tour_id FROM tours WHERE slug = 'hundred-islands'),     (SELECT spot_id FROM tourist_spots WHERE slug = 'hundred-islands'),     1),
    ((SELECT tour_id FROM tours WHERE slug = 'patar-beach'),         (SELECT spot_id FROM tourist_spots WHERE slug = 'patar-beach'),         1),
    ((SELECT tour_id FROM tours WHERE slug = 'enchanted-cave'),      (SELECT spot_id FROM tourist_spots WHERE slug = 'enchanted-cave'),      1),
    ((SELECT tour_id FROM tours WHERE slug = 'enchanted-cave'),      (SELECT spot_id FROM tourist_spots WHERE slug = 'bolinao-falls'),       2),
    ((SELECT tour_id FROM tours WHERE slug = 'cape-bolinao'),        (SELECT spot_id FROM tourist_spots WHERE slug = 'cape-bolinao'),        1),
    ((SELECT tour_id FROM tours WHERE slug = 'lingayen-gulf'),       (SELECT spot_id FROM tourist_spots WHERE slug = 'lingayen-gulf'),       1),
    ((SELECT tour_id FROM tours WHERE slug = 'manaoag-church'),      (SELECT spot_id FROM tourist_spots WHERE slug = 'manaoag-church'),      1),
    ((SELECT tour_id FROM tours WHERE slug = 'bolinao-falls'),       (SELECT spot_id FROM tourist_spots WHERE slug = 'bolinao-falls'),       1),
    ((SELECT tour_id FROM tours WHERE slug = 'cabongaoan-beach'),    (SELECT spot_id FROM tourist_spots WHERE slug = 'cabongaoan-beach'),    1),
    ((SELECT tour_id FROM tours WHERE slug = 'tondol-beach'),        (SELECT spot_id FROM tourist_spots WHERE slug = 'tondol-beach'),        1),
    ((SELECT tour_id FROM tours WHERE slug = 'tambobong-beach'),     (SELECT spot_id FROM tourist_spots WHERE slug = 'tambobong-beach'),     1),
    ((SELECT tour_id FROM tours WHERE slug = 'sky-plaza'),           (SELECT spot_id FROM tourist_spots WHERE slug = 'sky-plaza'),           1),
    ((SELECT tour_id FROM tours WHERE slug = 'tayug-sunflower'),     (SELECT spot_id FROM tourist_spots WHERE slug = 'tayug-sunflower'),     1),
    ((SELECT tour_id FROM tours WHERE slug = 'saint-james-bolinao'), (SELECT spot_id FROM tourist_spots WHERE slug = 'saint-james-bolinao'), 1),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-capitol'),  (SELECT spot_id FROM tourist_spots WHERE slug = 'pangasinan-capitol'),  1),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-capitol'),  (SELECT spot_id FROM tourist_spots WHERE slug = 'lingayen-gulf'),       2);

-- ─── Tour inclusions ────────────────────────────────────────────────────────
INSERT INTO tour_inclusions (tour_id, item, sort_order) VALUES
    ((SELECT tour_id FROM tours WHERE slug = 'hundred-islands'), 'Local boat crew', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'hundred-islands'), 'Life vest', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'hundred-islands'), 'Island hopping (3 islands)', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'hundred-islands'), 'Snorkeling equipment', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'patar-beach'), 'Cottage rental', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'patar-beach'), 'Welcome coconut drink', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'patar-beach'), 'Bonfire setup', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'patar-beach'), 'Sunset guided walk', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'enchanted-cave'), 'Cave entry fee', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'enchanted-cave'), 'Life vest', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'enchanted-cave'), 'Falls access', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'enchanted-cave'), 'Tour guide', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'cape-bolinao'), 'Lighthouse climb access', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'cape-bolinao'), 'Historical guide', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'cape-bolinao'), 'Coastal trail walk', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'cape-bolinao'), 'Photo stops', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'lingayen-gulf'), 'Sunrise viewing', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'lingayen-gulf'), 'Historical markers tour', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'lingayen-gulf'), 'Bangus (milkfish) breakfast', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'lingayen-gulf'), 'Guide', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'manaoag-church'), 'Church tour guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'manaoag-church'), 'Historical walk', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'manaoag-church'), 'Souvenir voucher', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'manaoag-church'), 'Light refreshments', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'bolinao-falls'), 'Falls entry fee', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'bolinao-falls'), 'Life vest', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'bolinao-falls'), 'Nature guide', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'bolinao-falls'), 'Freshwater swimming', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'bangus-festival'), 'Festival guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'bangus-festival'), 'Street food tour', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'bangus-festival'), 'Cultural show access', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'bangus-festival'), 'Bangus lunch', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'cabongaoan-beach'), 'Beach access', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'cabongaoan-beach'), 'Tidal pool guide', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'cabongaoan-beach'), 'Snorkeling equipment', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'cabongaoan-beach'), 'Shoreline walk', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'tondol-beach'), 'Sandbar guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'tondol-beach'), 'Boat ride to islet', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'tondol-beach'), 'Fresh coconut drink', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'tondol-beach'), 'Photography stops', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'tambobong-beach'), 'Boat crew', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'tambobong-beach'), 'Snorkeling gear', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'tambobong-beach'), 'Colibra Island visit', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'tambobong-beach'), 'Packed lunch', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'sky-plaza'), 'Trekking guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'sky-plaza'), 'Zipline access', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'sky-plaza'), 'Cristo Rey statue visit', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'sky-plaza'), 'Picnic area', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'tayug-sunflower'), 'Park entry', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'tayug-sunflower'), 'Flower field walk', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'tayug-sunflower'), 'Vegetable picking', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'tayug-sunflower'), 'Photo opportunities', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'saint-james-bolinao'), 'Church tour guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'saint-james-bolinao'), 'Historical walk', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'saint-james-bolinao'), 'Museum visit', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'saint-james-bolinao'), 'Photo stops', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-capitol'), 'Capitol tour guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-capitol'), 'Gulf historical markers', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-capitol'), 'Park walk', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-capitol'), 'Sunset viewing', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'pista-y-dayat'), 'Festival guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'pista-y-dayat'), 'Beach party access', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'pista-y-dayat'), 'Pageant viewing', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'pista-y-dayat'), 'Street food tour', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'bagoong-festival'), 'Festival guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'bagoong-festival'), 'Bagoong tasting', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'bagoong-festival'), 'Cultural show', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'bagoong-festival'), 'Market tour', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'puto-festival'), 'Festival guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'puto-festival'), 'Puto tasting', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'puto-festival'), 'Eating contest entry', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'puto-festival'), 'Cultural street dance viewing', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-longganisa'), 'Local food guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-longganisa'), 'Longganisa tasting', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-longganisa'), 'Market tour', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-longganisa'), 'Recipe story session', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'pigar-pigar'), 'Street food guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'pigar-pigar'), 'Pigar-pigar serving', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'pigar-pigar'), 'Night market walk', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'pigar-pigar'), 'Local drinks', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'puto-calasiao'), 'Puto tasting', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'puto-calasiao'), 'Bakery visit', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'puto-calasiao'), 'Recipe walk', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'puto-calasiao'), 'Pasalubong shopping guide', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'tupig'), 'Tupig grilling demo', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'tupig'), 'Tasting session', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'tupig'), 'MacArthur Highway vendor walk', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'tupig'), 'Pasalubong guide', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-bangus'), 'Bangus farm visit', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-bangus'), 'Cooking demo', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-bangus'), 'Seafood lunch', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'pangasinan-bangus'), 'Market tour', 3),

    ((SELECT tour_id FROM tours WHERE slug = 'talong-festival'), 'Festival guide', 0),
    ((SELECT tour_id FROM tours WHERE slug = 'talong-festival'), 'Cook-off viewing', 1),
    ((SELECT tour_id FROM tours WHERE slug = 'talong-festival'), 'Street dance parade', 2),
    ((SELECT tour_id FROM tours WHERE slug = 'talong-festival'), 'Eggplant tasting', 3);
