<?php
/**
 * Generates sql/03_seed_catalog.sql from data/spots.json (never the old
 * sql/legacy/seed-spots*.sql dumps — see docs/DBA/DBA_REDEVELOPMENT_HANDOFF.md §5.2).
 *
 * Mechanical fields (name, descriptions, image, lat/lng, activities, gallery,
 * tips) are read straight from spots.json. Fields that need a judgment call
 * (splitting "entrance" into fee rows, splitting "hours" into open/close
 * times, deciding which "stats" row becomes which real column) are not
 * generic enough to parse automatically without guessing, so they are listed
 * explicitly in the $OVERRIDES table below, one entry per record, so a
 * reviewer can check each decision against the source JSON next to it.
 *
 * Run: php -I scripts/gen_catalog_seed.php > sql/03_seed_catalog.sql
 */

$root = dirname(__DIR__);
$spots = json_decode(file_get_contents("$root/data/spots.json"), true);

function sqlStr(?string $value): string
{
    if ($value === null || $value === '') {
        return 'NULL';
    }
    return "'" . str_replace("'", "''", $value) . "'";
}

function sqlNum($value): string
{
    return ($value === null || $value === '') ? 'NULL' : $value;
}

// cape-bojeador is outside Pangasinan (Ilocos Norte) and fails the coordinate
// CHECK; dropped per handoff §12.1. Its tour is dropped too, in 04_seed_tours.sql.
const DROP_IDS = ['cape-bojeador'];

// "Alaminos" and "Alaminos City" both name the same LGU; "Dagupan" means
// Dagupan City. Every other `location` value already matches a municipality name.
const LOCATION_TO_SLUG = [
    'Alaminos City' => 'alaminos-city',
    'Alaminos' => 'alaminos-city',
    'Dagupan' => 'dagupan-city',
    'Bolinao' => 'bolinao',
    'Lingayen' => 'lingayen',
    'Manaoag' => 'manaoag',
    'Burgos' => 'burgos',
    'Dasol' => 'dasol',
    'Anda' => 'anda',
    'Calasiao' => 'calasiao',
    'Villasis' => 'villasis',
    'Natividad' => 'natividad',
    'Tayug' => 'tayug',
];

// One entry per surviving spots.json id. See docs/DBA/DBA_REDEVELOPMENT_HANDOFF.md
// §5.2 for the general mapping rules these follow.
$OVERRIDES = [
    // ── Nature / Beach / Historical → tourist_spots ──
    'hundred-islands' => ['opening' => '07:00', 'closing' => '17:00', 'year_established' => 1940,
        'best_time' => 'Nov – May', 'fees' => [['Adult', 200, null, null], ['Child', 100, null, null]]],
    'bolinao-falls' => ['opening' => '07:00', 'closing' => '17:00', 'spot_type' => 'Multi-tier waterfall',
        'best_time' => 'Year-round', 'fees' => [['Per person', 30, 50, null]]],
    'enchanted-cave' => ['opening' => '08:00', 'closing' => '17:00', 'spot_type' => 'Cave Pool',
        'best_time' => 'Year-round', 'fees' => [['Per person', 80, 100, null]]],
    'cape-bolinao' => ['opening' => '08:00', 'closing' => '17:00', 'year_established' => 1903,
        'fees' => [['Exterior', 0, null, null], ['Lighthouse climb', 20, null, 'Climb to the top']]],
    'lingayen-gulf' => ['is_open_24h' => true, 'spot_type' => 'Gray Sand Beach',
        'fees' => [['Entrance', 0, null, null]]],
    'manaoag-church' => ['opening' => '04:00', 'closing' => '21:00', 'year_established' => 1610,
        'fees' => [['Entrance', 0, null, null]]],
    'patar-beach' => ['is_open_24h' => true, 'spot_type' => 'Golden Sand Beach',
        'fees' => [['Per person', 20, null, null]]],
    'cabongaoan-beach' => ['is_open_24h' => true, 'spot_type' => 'White Sand Beach',
        'fees' => [['Per person', 150, null, null]]],
    'tambobong-beach' => ['is_open_24h' => true, 'spot_type' => 'White Sand Beach',
        'fees' => [['Entrance', 0, null, 'Resort fees vary']]],
    'tondol-beach' => ['is_open_24h' => true, 'spot_type' => 'White Sandbar',
        'fees' => [['Per person', 50, null, null]]],
    'pangasinan-capitol' => ['schedule_note' => 'Office hours (grounds always open)', 'year_established' => 1918,
        'fees' => [['Entrance', 0, null, null]]],
    'saint-james-bolinao' => ['schedule_note' => 'Open daily', 'year_established' => 1609,
        'fees' => [['Entrance', 0, null, null]]],
    'sky-plaza' => ['schedule_note' => 'Open daily', 'spot_type' => 'Mountain Park',
        'fees' => [['Entrance', 0, null, 'Activities such as the zipline have separate fees']]],
    'tayug-sunflower' => ['schedule_note' => 'Seasonal (check schedule)', 'spot_type' => 'Eco Park',
        'best_time' => 'Early summer (blooming season)', 'fees' => [['Per person', 100, null, null]]],

    // ── Food → delicacies ──
    'pangasinan-longganisa' => ['delicacy_type' => 'Sausage', 'price_note' => 'Prices vary',
        'where_to_buy' => 'Alaminos public market, 5AM – 6PM'],
    'pigar-pigar' => ['delicacy_type' => 'Street Food', 'price_note' => 'Prices vary',
        'where_to_buy' => 'Galvan Street night stalls, 5PM – 2AM'],
    'puto-calasiao' => ['delicacy_type' => 'Rice Cake', 'price_note' => 'Prices vary',
        'where_to_buy' => 'Near Calasiao Church, available daily'],
    'tupig' => ['delicacy_type' => 'Rice Cake', 'price_note' => 'Prices vary',
        'where_to_buy' => 'Vendors along the MacArthur Highway, available daily'],
    'pangasinan-bangus' => ['delicacy_type' => 'Seafood', 'price_note' => 'Prices vary',
        'where_to_buy' => 'Dagupan City Fish Port and public markets, available daily'],

    // ── Festival → festivals ──
    'bangus-festival' => ['month_start' => 4, 'month_end' => 5, 'featured_delicacy' => 'pangasinan-bangus'],
    'bagoong-festival' => ['schedule_note' => 'Date varies yearly'],
    'pista-y-dayat' => ['month_start' => 5, 'fixed_day' => 1],
    'puto-festival' => ['month_start' => 12, 'featured_delicacy' => 'puto-calasiao'],
    'talong-festival' => ['month_start' => 1],
];

$spotRows = $feeRows = $imageRows = $tipRows = $spotActivityRows = [];
$delicacyRows = [];
$festivalRows = $festivalActivityRows = [];
$allActivities = [];

foreach ($spots as $s) {
    if (in_array($s['id'], DROP_IDS, true)) {
        continue;
    }
    foreach ($s['activities'] as $a) {
        $allActivities[$a] = true;
    }
    $muniSlug = LOCATION_TO_SLUG[$s['location']] ?? strtolower(str_replace(' ', '-', $s['location']));
    $ov = $OVERRIDES[$s['id']] ?? [];

    if (in_array($s['category'], ['Nature', 'Beach', 'Historical'], true)) {
        $isOpen24h = !empty($ov['is_open_24h']);
        $spotRows[] = [
            'slug' => $s['id'],
            'municipality_slug' => $muniSlug,
            'category' => $s['category'],
            'name' => $s['title'],
            'spot_type' => $ov['spot_type'] ?? null,
            'short_desc' => $s['shortDesc'],
            'description' => $s['description'],
            'image' => $s['image'],
            'is_open_24h' => $isOpen24h,
            'opening' => $isOpen24h ? null : ($ov['opening'] ?? null),
            'closing' => $isOpen24h ? null : ($ov['closing'] ?? null),
            'schedule_note' => $ov['schedule_note'] ?? null,
            'year_established' => $ov['year_established'] ?? null,
            'best_time' => $ov['best_time'] ?? null,
            'contact_phone' => ($s['contact'] !== 'N/A' && $s['contact'] !== '') ? $s['contact'] : null,
            'website' => $s['website'] !== '' ? $s['website'] : null,
            'lat' => $s['lat'],
            'lng' => $s['lng'],
        ];
        foreach (($ov['fees'] ?? []) as [$label, $min, $max, $note]) {
            $feeRows[] = [$s['id'], $label, $min, $max, $note];
        }
        foreach ($s['gallery'] as $i => $url) {
            $imageRows[] = [$s['id'], $url, $i];
        }
        foreach ($s['tips'] as $i => $tip) {
            $tipRows[] = [$s['id'], $tip, $i];
        }
        foreach ($s['activities'] as $a) {
            $spotActivityRows[] = [$s['id'], $a];
        }
    } elseif ($s['category'] === 'Food') {
        $delicacyRows[] = [
            'slug' => $s['id'],
            'municipality_slug' => $muniSlug,
            'name' => $s['title'],
            'delicacy_type' => $ov['delicacy_type'] ?? null,
            'short_desc' => $s['shortDesc'],
            'description' => $s['description'],
            'image' => $s['image'],
            'price_note' => $ov['price_note'] ?? null,
            'where_to_buy' => $ov['where_to_buy'] ?? null,
        ];
    } elseif ($s['category'] === 'Festival') {
        $festivalRows[] = [
            'slug' => $s['id'],
            'municipality_slug' => $muniSlug,
            'name' => $s['title'],
            'short_desc' => $s['shortDesc'],
            'description' => $s['description'],
            'image' => $s['image'],
            'month_start' => $ov['month_start'] ?? null,
            'month_end' => $ov['month_end'] ?? null,
            'fixed_day' => $ov['fixed_day'] ?? null,
            'schedule_note' => $ov['schedule_note'] ?? null,
            'featured_delicacy' => $ov['featured_delicacy'] ?? null,
        ];
        foreach ($s['activities'] as $a) {
            $festivalActivityRows[] = [$s['id'], $a];
        }
    }
}

function activitySlug(string $name): string
{
    return strtolower(trim(preg_replace('/[^a-z0-9]+/i', '-', $name), '-'));
}

$out = [];
$out[] = "-- ─────────────────────────────────────────────────────────────────────────────";
$out[] = "-- Tara Pangasinan — Catalog Seed (tourist_spots, delicacies, festivals)";
$out[] = "-- GENERATED by scripts/gen_catalog_seed.php from data/spots.json — do not";
$out[] = "-- hand-edit the generated rows; edit the script's \$OVERRIDES table and";
$out[] = "-- regenerate instead. See that file for how each field was derived.";
$out[] = "-- cape-bojeador (Ilocos Norte) is dropped: handoff §12.1.";
$out[] = "-- ─────────────────────────────────────────────────────────────────────────────";
$out[] = "";
$out[] = "USE tara_pangasinan;";
$out[] = "";

// ─── Activities master list ──────────────────────────────────────────────────
$out[] = "-- ─── Activities (deduplicated across every spots.json record) ────────────────";
$out[] = "INSERT INTO activities (name, slug) VALUES";
$lines = [];
foreach (array_keys($allActivities) as $a) {
    $lines[] = '    (' . sqlStr($a) . ', ' . sqlStr(activitySlug($a)) . ')';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

// ─── tourist_spots ────────────────────────────────────────────────────────────
$out[] = "-- ─── Tourist spots ──────────────────────────────────────────────────────────";
$out[] = "INSERT INTO tourist_spots";
$out[] = "    (municipality_id, category_id, slug, name, spot_type, short_desc, description, image,";
$out[] = "     lat, lng, is_open_24h, opening_time, closing_time, schedule_note, year_established,";
$out[] = "     best_time_to_visit, contact_phone, website)";
$out[] = "VALUES";
$lines = [];
foreach ($spotRows as $r) {
    $lines[] = "    ((SELECT municipality_id FROM municipalities WHERE slug = " . sqlStr($r['municipality_slug']) . '), '
        . "(SELECT category_id FROM categories WHERE name = " . sqlStr($r['category']) . '), '
        . sqlStr($r['slug']) . ', ' . sqlStr($r['name']) . ', ' . sqlStr($r['spot_type']) . ', '
        . sqlStr($r['short_desc']) . ', ' . sqlStr($r['description']) . ', ' . sqlStr($r['image']) . ', '
        . sqlNum($r['lat']) . ', ' . sqlNum($r['lng']) . ', ' . ($r['is_open_24h'] ? 1 : 0) . ', '
        . sqlStr($r['opening']) . ', ' . sqlStr($r['closing']) . ', ' . sqlStr($r['schedule_note']) . ', '
        . sqlNum($r['year_established']) . ', ' . sqlStr($r['best_time']) . ', '
        . sqlStr($r['contact_phone']) . ', ' . sqlStr($r['website']) . ')';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

$out[] = "-- ─── Spot fees ──────────────────────────────────────────────────────────────";
$out[] = "INSERT INTO spot_fees (spot_id, fee_label, amount_min, amount_max, note) VALUES";
$lines = [];
foreach ($feeRows as [$slug, $label, $min, $max, $note]) {
    $lines[] = "    ((SELECT spot_id FROM tourist_spots WHERE slug = " . sqlStr($slug) . '), '
        . sqlStr($label) . ', ' . sqlNum($min) . ', ' . sqlNum($max) . ', ' . sqlStr($note) . ')';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

$out[] = "-- ─── Spot images (gallery[]) ────────────────────────────────────────────────";
$out[] = "INSERT INTO spot_images (spot_id, image_url, sort_order) VALUES";
$lines = [];
foreach ($imageRows as [$slug, $url, $i]) {
    $lines[] = "    ((SELECT spot_id FROM tourist_spots WHERE slug = " . sqlStr($slug) . '), ' . sqlStr($url) . ", $i)";
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

$out[] = "-- ─── Spot tips ──────────────────────────────────────────────────────────────";
$out[] = "INSERT INTO spot_tips (spot_id, tip, sort_order) VALUES";
$lines = [];
foreach ($tipRows as [$slug, $tip, $i]) {
    $lines[] = "    ((SELECT spot_id FROM tourist_spots WHERE slug = " . sqlStr($slug) . '), ' . sqlStr($tip) . ", $i)";
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

$out[] = "-- ─── Spot activities ────────────────────────────────────────────────────────";
$out[] = "INSERT INTO spot_activities (spot_id, activity_id) VALUES";
$lines = [];
foreach ($spotActivityRows as [$slug, $activity]) {
    $lines[] = "    ((SELECT spot_id FROM tourist_spots WHERE slug = " . sqlStr($slug) . '), '
        . "(SELECT activity_id FROM activities WHERE name = " . sqlStr($activity) . '))';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

// ─── delicacies ───────────────────────────────────────────────────────────────
$out[] = "-- ─── Delicacies ─────────────────────────────────────────────────────────────";
$out[] = "INSERT INTO delicacies (municipality_id, slug, name, delicacy_type, short_desc, description, image, price_note, where_to_buy) VALUES";
$lines = [];
foreach ($delicacyRows as $r) {
    $lines[] = "    ((SELECT municipality_id FROM municipalities WHERE slug = " . sqlStr($r['municipality_slug']) . '), '
        . sqlStr($r['slug']) . ', ' . sqlStr($r['name']) . ', ' . sqlStr($r['delicacy_type']) . ', '
        . sqlStr($r['short_desc']) . ', ' . sqlStr($r['description']) . ', ' . sqlStr($r['image']) . ', '
        . sqlStr($r['price_note']) . ', ' . sqlStr($r['where_to_buy']) . ')';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

// ─── festivals ────────────────────────────────────────────────────────────────
$out[] = "-- ─── Festivals ──────────────────────────────────────────────────────────────";
$out[] = "INSERT INTO festivals (municipality_id, featured_delicacy_id, slug, name, short_desc, description, image, month_start, month_end, fixed_day, schedule_note) VALUES";
$lines = [];
foreach ($festivalRows as $r) {
    $featured = $r['featured_delicacy']
        ? "(SELECT delicacy_id FROM delicacies WHERE slug = " . sqlStr($r['featured_delicacy']) . ')'
        : 'NULL';
    $lines[] = "    ((SELECT municipality_id FROM municipalities WHERE slug = " . sqlStr($r['municipality_slug']) . '), '
        . $featured . ', ' . sqlStr($r['slug']) . ', ' . sqlStr($r['name']) . ', '
        . sqlStr($r['short_desc']) . ', ' . sqlStr($r['description']) . ', ' . sqlStr($r['image']) . ', '
        . sqlNum($r['month_start']) . ', ' . sqlNum($r['month_end']) . ', ' . sqlNum($r['fixed_day']) . ', '
        . sqlStr($r['schedule_note']) . ')';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

$out[] = "-- ─── Festival activities ────────────────────────────────────────────────────";
$out[] = "INSERT INTO festival_activities (festival_id, activity_id) VALUES";
$lines = [];
foreach ($festivalActivityRows as [$slug, $activity]) {
    $lines[] = "    ((SELECT festival_id FROM festivals WHERE slug = " . sqlStr($slug) . '), '
        . "(SELECT activity_id FROM activities WHERE name = " . sqlStr($activity) . '))';
}
$out[] = implode(",\n", $lines) . ';';
$out[] = "";

file_put_contents('php://stdout', implode("\n", $out) . "\n");
