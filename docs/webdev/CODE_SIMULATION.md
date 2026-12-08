# Tara Pangasinan — Complete System Flow & Code Simulation

> This document traces **every use case** through the real source files. For each flow, you see exactly what the user does, what the browser sends, which PHP file handles it, what SQL runs, and what JSON comes back. All code is real — extracted directly from the project.

---

## Table of Contents

1. [System Architecture Overview](#1-system-architecture-overview)
2. [The Shared Foundation (Includes)](#2-the-shared-foundation-includes)
3. [How Every Page Loads (Page Bootstrap)](#3-how-every-page-loads-page-bootstrap)
4. [Use Case 1: Register](#4-use-case-1-register)
5. [Use Case 2: Login](#5-use-case-2-login)
6. [Use Case 3: Load the Spots Catalog](#6-use-case-3-load-the-spots-catalog)
7. [Use Case 4: Save / Unsave a Spot](#7-use-case-4-save--unsave-a-spot)
8. [Use Case 5: Reviews — Full CRUD](#8-use-case-5-reviews--full-crud)
9. [Use Case 6: Plan a Trip (Booking) — Full CRUD](#9-use-case-6-plan-a-trip-booking--full-crud)
10. [Use Case 7: Edit Profile & Change Password](#10-use-case-7-edit-profile--change-password)
11. [Use Case 8: Contact Form](#11-use-case-8-contact-form)
12. [Use Case 9: Logout](#12-use-case-9-logout)
13. [Complete File Map Reference](#13-complete-file-map-reference)

---

## 1. System Architecture Overview

```
Browser (HTML + CSS + JS)
        |
        |  fetch() AJAX calls
        v
  js/api.js   <-- single entry point for ALL server communication
        |
        |  HTTP POST / GET  (JSON over the wire)
        v
  api/<module>/<action>.php    e.g. api/reviews/create.php
        |
        |  require_once
        v
  includes/   <-- shared helpers (session, db, auth, validation, response)
        |
        |  PDO Prepared Statements
        v
  MySQL: tara_pangasinan  (14 tables)
```

**Key Principle:** The browser only talks to `js/api.js`. It never builds SQL. It never trusts its own math. Everything authoritative lives in PHP.

---

## 2. The Shared Foundation (Includes)

Every PHP endpoint starts by loading these shared files. Understanding them means understanding 80% of the system.

### config/database.php — Credentials

```php
// config/database.php
return [
    'host'     => 'localhost',
    'port'     => 3306,
    'dbname'   => 'tara_pangasinan',
    'user'     => 'root',
    'password' => '',        // XAMPP default — empty string
    'charset'  => 'utf8mb4',
];
```

This file returns a plain PHP array. It is `require`d (not `include`d) so that the array becomes its return value, which `db.php` captures as `$cfg`.

---

### includes/db.php — The PDO Connection

```php
// includes/db.php
if (!isset($pdo)) {                          // Guard: only connect once per request
    $cfg = require __DIR__ . '/../config/database.php';

    $dsn = sprintf(
        'mysql:host=%s;port=%d;dbname=%s;charset=%s',
        $cfg['host'], $cfg['port'], $cfg['dbname'], $cfg['charset']
    );

    $options = [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION, // throw on SQL error
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,       // return named arrays
        PDO::ATTR_EMULATE_PREPARES   => false,                  // REAL prepared statements
    ];

    try {
        $pdo = new PDO($dsn, $cfg['user'], $cfg['password'], $options);
    } catch (PDOException $e) {
        error_log('PDO connection error: ' . $e->getMessage());
        http_response_code(500);
        echo json_encode(['success' => false, 'error' => 'Database connection failed.']);
        exit;
    }
}
```

> **Why `PDO::ATTR_EMULATE_PREPARES => false` matters:** This forces MySQL to use real prepared statements. SQL injection is impossible because the SQL structure and the user data travel to MySQL in two completely separate network packets. MySQL never sees user input concatenated into SQL text.

---

### includes/session.php — Session Bootstrap

```php
// includes/session.php
if (session_status() === PHP_SESSION_NONE) {
    session_set_cookie_params([
        'lifetime' => 60 * 60 * 24 * 7,  // 7-day session persistence
        'path'     => '/',
        'secure'   => false,              // set to true in production (HTTPS only)
        'httponly' => true,               // JS in the browser cannot read PHPSESSID
        'samesite' => 'Lax',             // blocks CSRF on cross-site POST requests
    ]);
    session_start();
}

function current_user_id(): ?int {
    return isset($_SESSION['user_id']) ? (int) $_SESSION['user_id'] : null;
}

function is_logged_in(): bool {
    return current_user_id() !== null;
}
```

> **The session only ever stores `user_id`.** The full user profile (name, email, bio) is always re-fetched from the database on every API call. This means if the user changes their name, every subsequent page immediately shows the new name — no stale cache.

---

### includes/auth.php — The Auth Guard

```php
// includes/auth.php
function require_login(): int {
    if (!is_logged_in()) {
        // json_error() sends HTTP 401 and calls exit()
        // Code after this line NEVER runs if user is not logged in
        json_error('You must be logged in to do that.', 'auth_required', 401);
    }
    return current_user_id();
}
```

Every protected endpoint starts with `$userId = require_login();`. If the session has no `user_id`, a **HTTP 401 JSON error** is sent and the PHP script terminates. The endpoint logic never executes.

---

### includes/response.php — JSON Output Helpers

```php
// Every endpoint uses one of these two functions to respond:

function json_success($data = null, string $message = ''): void {
    $payload = ['success' => true];
    if ($data    !== null) $payload['data']    = $data;
    if ($message !== '')   $payload['message'] = $message;
    json_response($payload, 200);   // sets Content-Type: application/json, then calls exit()
}

function json_error(string $error, $code = 'error', int $status = 400): void {
    json_response([
        'success' => false,
        'error'   => $error,
        'code'    => $code,
    ], $status);   // HTTP 401, 404, 409, 422, etc. — then calls exit()
}

// Reads the raw JSON body sent by Api.post():
function read_json_body(): array {
    $raw  = file_get_contents('php://input');
    $data = json_decode($raw, true);
    if (!is_array($data)) json_error('Request body is not valid JSON.', 'invalid_json', 400);
    return $data;
}
```

> Both `json_success` and `json_error` call `exit()` internally through `json_response()`. Once a response is sent, execution stops. No endpoint can accidentally send two responses.

---

### includes/validation.php — Input Sanitizers

```php
// Trim and truncate string input (defends against oversized payloads):
function clean_str($value, int $max = 500): string { ... }

// Cast to integer, clamped between min and max:
function clean_int($value, int $min = PHP_INT_MIN, int $max = PHP_INT_MAX): int { ... }

// PHP's built-in email format validator:
function valid_email(string $email): bool {
    return (bool) filter_var($email, FILTER_VALIDATE_EMAIL);
}

// Validates URL slugs like "hundred-islands":
function valid_slug(string $slug): bool {
    return (bool) preg_match('/^[a-z0-9][a-z0-9-]{0,79}$/', $slug);
}

// Abort with HTTP 422 if any required field is missing from $body:
function require_fields(array $body, array $required): array { ... }
```

---

### js/api.js — The Browser AJAX Wrapper

Loaded **before** `main.js` on every HTML page. Exposes `window.Api` globally.

```javascript
// js/api.js (core request function)
const request = async (method, path, body) => {
    let url = `${BASE}${path}`;    // BASE = /tara-pangasinan/api/

    const init = {
        method,
        credentials: 'same-origin',     // CRITICAL: always sends the PHPSESSID cookie
        headers: { 'Accept': 'application/json' }
    };

    if (method !== 'GET') {
        if (body instanceof FormData) {
            // File uploads: let browser set Content-Type with multipart boundary
            init.body = body;
        } else {
            // Regular JSON body
            init.headers['Content-Type'] = 'application/json';
            init.body = JSON.stringify(body || {});
        }
    }

    const res  = await fetch(url, init);
    const json = await res.json();

    if (!json.success) {
        // Throw a structured error that callers can inspect
        throw new ApiError(json.error, json.code, res.status);
    }
    return json.data;   // unwrap the success envelope, return just the payload
};

window.Api = {
    get:  (path, query) => request('GET',  path, query),
    post: (path, body)  => request('POST', path, body),
    ApiError,   // exported so callers can check: catch(err) { if (err instanceof Api.ApiError) }
};
```

> **`credentials: 'same-origin'`** is the most critical setting. Without it, the browser would strip the `PHPSESSID` cookie from every AJAX request, and the server would see every call as a logged-out guest — even from a logged-in user.

---

## 3. How Every Page Loads (Page Bootstrap)

When a user navigates to any page (e.g., `home.html`), this exact sequence executes:

```
1. Browser requests home.html from Apache/XAMPP
2. Browser fetches all CSS files (css/global/base.css, css/pages/home.css, etc.)
3. Browser loads js/api.js
       --> window.Api is now globally available
4. Browser loads js/main.js
       --> DOMContentLoaded event fires
       --> Page init function is called
5. main.js calls:
       const sessionData = await Api.get('auth/session.php')
       --> GET /api/auth/session.php
       --> PHP checks $_SESSION['user_id']
       --> Logged in:  { logged_in: true,  user: { id, email, first_name, phone, city, bio } }
       --> Not logged in: { logged_in: false }
6. main.js stores result in global `currentUser` variable
7. main.js updates the navbar:
       - Not logged in: shows "Log In" and "Register" buttons
       - Logged in: shows user's first name and avatar initials
8. Page-specific data loads:
       - home.html:    loadFeaturedSpots()
       - explore.html: loadSpots() with filter params
       - details.html: loadSpotDetail() + loadReviews()
       - profile.html: loadProfile() + loadBookings()
       - etc.
```

The session check on **every single page load** keeps the UI perfectly synchronized with the server's authentication state across all pages without any client-side storage tricks.

---

## 4. Use Case 1: Register

**Page:** `register.html`
**User action:** Types name, email, password → clicks "Create Account"

### Step 1 — Browser side (main.js)

```javascript
// main.js -- handleRegister()
const form = document.getElementById('register-form');

form.addEventListener('submit', async (e) => {
    e.preventDefault();   // prevent full-page form submit / reload

    const name     = document.getElementById('name').value.trim();
    const email    = document.getElementById('email').value.trim();
    const password = document.getElementById('password').value;

    // Client-side validation: provides fast user feedback
    // This is NOT the security layer — server validates independently
    if (name.length < 2) {
        showError('Please enter your full name.'); return;
    }
    if (password.length < 6) {
        showError('Password must be at least 6 characters.'); return;
    }

    try {
        // AJAX POST to server with JSON body
        const data = await Api.post('auth/register.php', { name, email, password });
        // Server returns: { user: { id: 7, email: 'c@x.com', first_name: 'Carlo', last_name: 'Reyes' } }

        // On success, redirect to the home page
        window.location.href = 'home.html';
    } catch (err) {
        // err.message = server's error string, e.g. "That email is already registered."
        // err.code    = machine code, e.g. "email_taken"
        // err.status  = HTTP status, e.g. 409
        showError(err.message);
    }
});
```

### Step 2 — Server side (api/auth/register.php)

```php
// api/auth/register.php

// Load all shared helpers
require_once '../../includes/session.php';    // starts PHP session
require_once '../../includes/response.php';   // json_success(), json_error()
require_once '../../includes/validation.php'; // clean_str(), valid_email(), require_fields()
require_once '../../includes/db.php';         // creates the $pdo PDO object

// Only allow POST method -- return 405 for anything else
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    json_error('Method not allowed.', 'method_not_allowed', 405);
}

// Parse the JSON body sent by Api.post()
$body = read_json_body();
// $body = ['name' => 'Carlo Reyes', 'email' => 'c@x.com', 'password' => 'abc123']

// Abort with HTTP 422 Unprocessable Entity if any required field is missing
require_fields($body, ['name', 'email', 'password']);

// Sanitize inputs
$fullName = clean_str($body['name'], 200);              // trim + max 200 chars
$email    = strtolower(clean_str($body['email'], 255)); // lowercase email
$password = (string) $body['password'];                 // do NOT sanitize passwords

// Server-side validation (runs even if user bypasses the JS)
if (!valid_email($email)) {
    json_error('Please provide a valid email address.', 'invalid_email', 422);
}
if (strlen($password) < 6) {
    json_error('Password must be at least 6 characters.', 'weak_password', 422);
}

// Split "Carlo Reyes" into first_name and last_name
$parts     = preg_split('/\s+/', trim($fullName), 2);
$firstName = $parts[0] ?? $fullName;   // "Carlo"
$lastName  = $parts[1] ?? '';          // "Reyes"

// Check email uniqueness against the database (second line of defense after UNIQUE constraint)
$stmt = $pdo->prepare('SELECT id FROM users WHERE email = ? LIMIT 1');
$stmt->execute([$email]);
if ($stmt->fetch()) {
    json_error('That email is already registered.', 'email_taken', 409);
    // HTTP 409 Conflict
}

// Hash password using bcrypt -- NEVER store plain text
$hash = password_hash($password, PASSWORD_DEFAULT);
// $hash looks like: "$2y$10$abcdefghijklmnopqrstuuVwxyz0123..." (60 characters)
// Even if the database is stolen, this hash cannot be reversed to the original password

// INSERT the new user row
$insert = $pdo->prepare('
    INSERT INTO users (email, password_hash, first_name, last_name)
    VALUES (?, ?, ?, ?)
');
$insert->execute([$email, $hash, $firstName, $lastName]);
$userId = (int) $pdo->lastInsertId();   // MySQL's auto-increment ID, e.g. 7

// Auto-login: set the session immediately after registration
$_SESSION['user_id'] = $userId;

// SECURITY: Rotate the session ID to prevent session fixation attack
// (attacker cannot pre-set a known session ID and then hijack after login)
session_regenerate_id(true);

// Return success response -- browser receives this and redirects
json_success([
    'user' => [
        'id'         => $userId,
        'email'      => $email,
        'first_name' => $firstName,
        'last_name'  => $lastName,
    ]
], 'Account created successfully.');
// HTTP 200, Content-Type: application/json
// Response: { "success": true, "data": { "user": {...} }, "message": "Account created successfully." }
```

**Database after this flow:**
```
users table — new row added:
id | email    | password_hash    | first_name | last_name | created_at
 7 | c@x.com  | $2y$10$abc...    | Carlo      | Reyes     | 2026-06-25 06:00:00
```

---

## 5. Use Case 2: Login

**Page:** `login.html`
**User action:** Enters email + password → clicks "Log In"

### Server (api/auth/login.php)

```php
$body     = read_json_body();
$email    = strtolower(clean_str($body['email']));
$password = (string) $body['password'];

// Look up user row by email (prepared statement, no SQL injection possible)
$stmt = $pdo->prepare('
    SELECT id, email, password_hash, first_name, last_name
    FROM users
    WHERE email = ?
    LIMIT 1
');
$stmt->execute([$email]);
$user = $stmt->fetch();
// $user = ['id' => 7, 'email' => 'c@x.com', 'password_hash' => '$2y$10$...', ...]
// OR $user = false (email not found)

// Verify password -- constant-time comparison prevents timing attacks
if (!$user || !password_verify($password, $user['password_hash'])) {
    // SECURITY: identical error message whether email is wrong OR password is wrong
    // This is called "user enumeration prevention"
    // An attacker cannot tell which one failed -- they cannot build a list of valid emails
    json_error('Invalid email or password.', 'invalid_credentials', 401);
}

// Establish the session
$_SESSION['user_id'] = (int) $user['id'];
session_regenerate_id(true);    // new session ID on every login (privilege escalation protection)

json_success([
    'user' => [
        'id'         => (int) $user['id'],
        'email'      => $user['email'],
        'first_name' => $user['first_name'],
        'last_name'  => $user['last_name'],
    ]
], 'Welcome back!');
```

> **Why `password_verify()` instead of `hash === hash`?** PHP's `password_verify()` is constant-time — it always takes the same amount of time to return, regardless of how many characters match. A string comparison with `===` can leak the correct prefix of a hash character-by-character through execution time differences (a timing attack). `password_verify()` makes that impossible.

---

## 6. Use Case 3: Load the Spots Catalog

**Pages:** `home.html`, `explore.html`
**What happens:** On page load, JS fetches all spots from the DB and renders cards.

### JS call (main.js)

```javascript
// main.js -- loadSpots()
async function loadSpots(filters = {}) {
    // filters example: { category: 'Beach', sort: 'rating', search: 'Bolinao' }
    const spots = await Api.get('spots/list.php', filters);
    // GET /api/spots/list.php?category=Beach&sort=rating&search=Bolinao
    renderSpotCards(spots);    // dynamically builds HTML cards in the DOM
}
```

### Server (api/spots/list.php) — 5 queries regardless of how many spots exist

```php
// 1. Read and sanitize query parameters
$category = clean_str($_GET['category'] ?? '', 40);   // 'Beach' or '' for all
$search   = clean_str($_GET['search']   ?? '', 100);  // 'Bolinao' or ''
$sort     = clean_str($_GET['sort']     ?? 'popular', 20);

// Build WHERE clause -- only add conditions that are actually present
$where  = [];
$params = [];

// WHITELIST: only allow known category values (prevents arbitrary column injection)
if ($category !== '' && in_array($category, ['Nature','Beach','Historical','Festival','Food'])) {
    $where[]  = 'category = ?';
    $params[] = $category;
}

if ($search !== '') {
    // LIKE with % wrapping -- searches both title and location fields
    $where[]  = '(title LIKE ? OR location LIKE ?)';
    $params[] = '%' . $search . '%';
    $params[] = '%' . $search . '%';
}

// ORDER BY is built from a whitelist, NEVER from raw user input
$orderBy = 'reviews_count DESC';          // 'popular' is the default
if ($sort === 'rating') $orderBy = 'rating DESC, reviews_count DESC';
if ($sort === 'name')   $orderBy = 'title ASC';

// QUERY 1: Fetch all spots matching the filters
$sql = 'SELECT id, title, location, category, rating, reviews_count,
               short_desc, description, image, lat, lng,
               hours, entrance, contact, website
        FROM spots';
if (!empty($where)) {
    $sql .= ' WHERE ' . implode(' AND ', $where);
}
$sql .= ' ORDER BY ' . $orderBy;

$stmt = $pdo->prepare($sql);
$stmt->execute($params);
$spots = $stmt->fetchAll();   // returns up to 8 rows

if (empty($spots)) {
    json_success([]);   // no spots match -- return empty array, not an error
}

// Collect all spot IDs to batch-fetch sub-tables
$ids         = array_column($spots, 'id');
// ['hundred-islands', 'patar-beach', 'manaoag', 'pindangan', ...]
$placeholder = implode(',', array_fill(0, count($ids), '?'));
// '?, ?, ?, ?, ?, ?, ?, ?'

// The N+1 Problem and why we avoid it:
// NAIVE approach: for each spot, run 4 separate queries for activities/gallery/tips/stats
//   = 1 + (8 spots * 4 queries) = 33 total queries
// OUR approach: 1 query per sub-table using IN() clause = exactly 5 queries always

// QUERY 2: All activities for all spots in one pass
$activities = fetchSubTable($pdo,
    "SELECT spot_id, activity FROM spot_activities WHERE spot_id IN ($placeholder) ORDER BY sort_order",
    $ids);
// Returns grouped by spot_id: ['hundred-islands' => [['activity'=>'Snorkeling'], ['activity'=>'Island hopping']], ...]

// QUERY 3: Gallery images
$gallery = fetchSubTable($pdo,
    "SELECT spot_id, image_url FROM spot_gallery WHERE spot_id IN ($placeholder) ORDER BY sort_order",
    $ids);

// QUERY 4: Tips
$tips = fetchSubTable($pdo,
    "SELECT spot_id, tip FROM spot_tips WHERE spot_id IN ($placeholder) ORDER BY sort_order",
    $ids);

// QUERY 5: Stats (visitor count, best season, etc.)
$stats = fetchSubTable($pdo,
    "SELECT spot_id, label, value FROM spot_stats WHERE spot_id IN ($placeholder) ORDER BY sort_order",
    $ids);

// Assemble the final JSON output -- merge all sub-tables onto each spot
$out = [];
foreach ($spots as $s) {
    $id    = $s['id'];
    $out[] = [
        'id'          => $id,
        'title'       => $s['title'],
        'location'    => $s['location'],
        'category'    => $s['category'],
        'rating'      => (float) $s['rating'],
        'reviews'     => (int) $s['reviews_count'],   // key 'reviews' matches old spots.json shape
        'shortDesc'   => $s['short_desc'],             // camelCase matches old spots.json shape
        'description' => $s['description'],
        'image'       => $s['image'],
        'lat'         => $s['lat'] !== null ? (float) $s['lat'] : null,
        'lng'         => $s['lng'] !== null ? (float) $s['lng'] : null,
        'hours'       => $s['hours'],
        'entrance'    => $s['entrance'],
        'contact'     => $s['contact'],
        'website'     => $s['website'],
        'activities'  => array_column($activities[$id] ?? [], 'activity'),
        'gallery'     => array_column($gallery[$id]    ?? [], 'image_url'),
        'tips'        => array_column($tips[$id]       ?? [], 'tip'),
        'stats'       => $stats[$id] ?? [],
    ];
}

json_success($out);
// HTTP 200:  { "success": true, "data": [ { spot1 }, { spot2 }, ... ] }
```

---

## 7. Use Case 4: Save / Unsave a Spot

**Pages:** `home.html`, `explore.html`, `details.html`
**User action:** Clicks the heart icon on a spot card.

### JS call (main.js)

```javascript
heartBtn.addEventListener('click', async () => {
    const spotId = heartBtn.dataset.spotId;   // e.g. 'hundred-islands'

    // OPTIMISTIC UI: flip the icon BEFORE the server responds
    // This makes the UI feel instant, not laggy
    heartBtn.classList.toggle('saved');

    try {
        const data = await Api.post('saved/toggle.php', { spot_id: spotId });
        // data = { spot_id: 'hundred-islands', saved: true }
        // Sync the icon to the server's authoritative answer
        heartBtn.classList.toggle('saved', data.saved);
    } catch (err) {
        // If the call failed, revert the optimistic flip
        heartBtn.classList.toggle('saved');
        // If user is not logged in, show a login prompt
        if (err.code === 'auth_required') showLoginPrompt();
    }
});
```

### Server (api/saved/toggle.php)

```php
// 1. Auth required -- guests cannot save spots
$userId = require_login();   // returns (int) user_id or aborts with HTTP 401

// 2. Parse and validate the spot ID
$body   = read_json_body();
$spotId = clean_str($body['spot_id'], 80);   // e.g. 'hundred-islands'
$force  = $body['force'] ?? null;             // 'save' | 'remove' | null (auto-toggle)

if (!valid_slug($spotId)) json_error('Invalid spot id.', 'invalid_id', 422);

// 3. Confirm the spot exists in the database
$exists = $pdo->prepare('SELECT 1 FROM spots WHERE id = ? LIMIT 1');
$exists->execute([$spotId]);
if (!$exists->fetch()) json_error('That destination does not exist.', 'not_found', 404);

// 4. Check the current saved state for this user-spot pair
$check = $pdo->prepare('SELECT 1 FROM saved_spots WHERE user_id = ? AND spot_id = ? LIMIT 1');
$check->execute([$userId, $spotId]);
$alreadySaved = (bool) $check->fetch();

// 5. Resolve the target state
$shouldSave = ($force === 'save')    ? true          // force-save
            : ($force === 'remove')  ? false         // force-remove
            : !$alreadySaved;                        // toggle: flip whatever it currently is

// 6. Execute the appropriate database operation
if ($shouldSave && !$alreadySaved) {
    $pdo->prepare('INSERT INTO saved_spots (user_id, spot_id) VALUES (?, ?)')
        ->execute([$userId, $spotId]);
    json_success(['spot_id' => $spotId, 'saved' => true], 'Saved to your list!');
}

if (!$shouldSave && $alreadySaved) {
    $pdo->prepare('DELETE FROM saved_spots WHERE user_id = ? AND spot_id = ?')
        ->execute([$userId, $spotId]);
    json_success(['spot_id' => $spotId, 'saved' => false], 'Removed from saved.');
}

// No-op case (e.g. force=save but it was already saved)
json_success(['spot_id' => $spotId, 'saved' => $alreadySaved], 'No change.');
```

**Tables touched:** `spots` (existence check), `saved_spots` (INSERT or DELETE)

---

## 8. Use Case 5: Reviews — Full CRUD

**Page:** `details.html?id=hundred-islands`

### 8a. CREATE a Review

**User action:** Selects 5 stars, types review text, optionally attaches a photo → Submit

#### JS call
```javascript
// FormData is used instead of a plain JSON object because this may include a file upload
const form = new FormData();
form.append('spot_id', 'hundred-islands');
form.append('rating',  5);
form.append('body',    'Absolutely breathtaking! A must-see destination.');
form.append('photo',   photoInput.files[0]);   // optional photo file

await Api.post('reviews/create.php', form);
// Api.post detects FormData and does NOT set Content-Type header
// (lets the browser set it with the multipart boundary automatically)
```

#### Server (api/reviews/create.php)
```php
require_login();             // HTTP 401 if not logged in
$user_id = $_SESSION['user_id'];

// With FormData uploads, PHP puts text fields in $_POST (not JSON body)
$spot_id = clean_str($_POST['spot_id']);         // 'hundred-islands'
$rating  = clean_int($_POST['rating'], 1, 5);    // clamped strictly 1 to 5
$body    = clean_str($_POST['body']);             // the review text

// Validate review text length
if (mb_strlen($body) < 10)   json_error('Review must be at least 10 characters.', 400);
if (mb_strlen($body) > 1000) json_error('Review cannot exceed 1000 characters.', 400);

// Verify the spot_id is a real spot (prevents orphaned reviews)
$exists = $pdo->prepare('SELECT 1 FROM spots WHERE id = ? LIMIT 1');
$exists->execute([$spot_id]);
if (!$exists->fetchColumn()) json_error('Spot not found.', 404);

// Prevent duplicate reviews (DB has UNIQUE(user_id, spot_id) as a second defense)
$dup = $pdo->prepare('SELECT 1 FROM reviews WHERE user_id = ? AND spot_id = ? LIMIT 1');
$dup->execute([$user_id, $spot_id]);
if ($dup->fetchColumn()) json_error('You have already reviewed this spot.', 409);

// Handle optional photo upload
$photo_url = null;
if (isset($_FILES['photo']) && $_FILES['photo']['error'] !== UPLOAD_ERR_NO_FILE) {
    $file = $_FILES['photo'];
    if ($file['size'] > 5 * 1024 * 1024) json_error('Photo must be less than 5MB.', 400);

    // Check actual MIME type by reading file bytes (not trusting the extension)
    $finfo = finfo_open(FILEINFO_MIME_TYPE);
    $mime  = finfo_file($finfo, $file['tmp_name']);
    finfo_close($finfo);

    $allowed = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
    if (!isset($allowed[$mime])) json_error('Photo must be JPG, PNG, or WEBP.', 400);

    // Random filename prevents path traversal attacks and name collisions
    $filename = 'rev_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $allowed[$mime];
    $upload_dir = __DIR__ . '/../../assets/images/reviews/';
    if (!is_dir($upload_dir)) mkdir($upload_dir, 0777, true);
    move_uploaded_file($file['tmp_name'], $upload_dir . $filename);
    $photo_url = 'assets/images/reviews/' . $filename;
}

// INSERT review + recompute spot's aggregate rating IN ONE TRANSACTION
// If either step fails, BOTH are rolled back -- DB stays consistent
$pdo->beginTransaction();
try {
    $ins = $pdo->prepare("
        INSERT INTO reviews (user_id, spot_id, rating, body, photo_url, created_at)
        VALUES (?, ?, ?, ?, ?, NOW())
    ");
    $ins->execute([$user_id, $spot_id, $rating, $body, $photo_url]);
    $review_id = (int) $pdo->lastInsertId();

    // Recompute using correlated subqueries (always accurate, never stale)
    $agg = $pdo->prepare("
        UPDATE spots SET
            rating        = (SELECT ROUND(AVG(rating), 1) FROM reviews WHERE spot_id = ?),
            reviews_count = (SELECT COUNT(*) FROM reviews WHERE spot_id = ?)
        WHERE id = ?
    ");
    $agg->execute([$spot_id, $spot_id, $spot_id]);

    $pdo->commit();
} catch (PDOException $e) {
    $pdo->rollBack();
    if ($photo_url && file_exists(__DIR__ . '/../../' . $photo_url)) {
        unlink(__DIR__ . '/../../' . $photo_url);   // clean up orphaned upload
    }
    throw $e;
}

// Fetch new totals so the browser can update the star rating display immediately
$new = $pdo->prepare('SELECT rating, reviews_count FROM spots WHERE id = ?');
$new->execute([$spot_id]);
$updated = $new->fetch();

json_success([
    'review_id'     => $review_id,
    'new_rating'    => (float) $updated['rating'],     // e.g. 4.7
    'reviews_count' => (int) $updated['reviews_count'], // e.g. 12
], 'Review posted successfully.');
```

**Tables touched:** `reviews` (INSERT), `spots` (UPDATE rating + reviews_count)

---

### 8b. READ Reviews (Paginated List)

**User action:** Scrolls to the reviews section on `details.html` — reviews load.

#### JS call
```javascript
const data = await Api.get('reviews/list.php', {
    spot_id: 'hundred-islands',
    limit:   10,    // 10 reviews per page
    offset:  0,     // first page
    rating:  0,     // 0 = all; 1-5 = filter by star rating
});
// data = { reviews: [ {...}, {...} ], total: 23, has_more: true }
renderReviews(data.reviews);
```

#### Server (api/reviews/list.php)
```php
$spot_id = clean_str($_GET['spot_id'] ?? '');
$limit   = clean_int($_GET['limit']  ?? 10, 1, 50);
$offset  = clean_int($_GET['offset'] ?? 0, 0, 10000);

// JOIN reviews with users -- so we always show the user's CURRENT name
// If a user renames themselves, old reviews reflect the new name automatically
$current_user_id = $_SESSION['user_id'] ?? 0;

$stmt = $pdo->prepare("
    SELECT
        r.id,
        r.user_id,
        r.rating,
        r.body,
        r.photo_url,
        r.created_at,
        CONCAT(u.first_name, ' ', u.last_name) AS user_name
    FROM reviews r
    INNER JOIN users u ON u.id = r.user_id
    WHERE r.spot_id = ?
    ORDER BY r.created_at DESC
    LIMIT ? OFFSET ?
");
$stmt->execute([$spot_id, $limit, $offset]);
$reviews = $stmt->fetchAll();

foreach ($reviews as &$r) {
    $r['rating']     = (int) $r['rating'];
    // is_owner: tells the frontend to show Edit/Delete buttons for this user's own reviews
    $r['is_owner']   = ((int) $r['user_id'] === $current_user_id);
    // Human-readable date: "June 2026"
    $r['date_label'] = date('F Y', strtotime($r['created_at']));
    // NEVER send user_id to the browser -- it's internal
    unset($r['user_id']);
}
unset($r);  // break reference

json_success([
    'reviews'  => $reviews,
    'total'    => $total,
    'has_more' => ($offset + $limit) < $total,   // tells JS whether to show "Load more"
]);
```

---

### 8c. UPDATE a Review

**User action:** Clicks "Edit" on their own review → changes rating or text → Save

#### JS call
```javascript
const formData = new FormData();
formData.append('review_id', 14);
formData.append('rating',    4);
formData.append('body',      'Great place, but very crowded on weekends.');
// Optionally: formData.append('photo', newPhotoFile); or formData.append('remove_photo', '1');
await Api.post('reviews/update.php', formData);
```

#### Server (api/reviews/update.php)
```php
require_login();
$review_id = clean_int($_POST['review_id'], 1);
$user_id   = $_SESSION['user_id'];

// OWNERSHIP CHECK: verify the review belongs to the currently logged-in user
// We return 404 (not 403) so an attacker cannot confirm whether review_id=14 exists for another user
// (This is called "ID enumeration prevention")
$check = $pdo->prepare("
    SELECT id, spot_id, photo_url FROM reviews
    WHERE id = ? AND user_id = ?
    LIMIT 1
");
$check->execute([$review_id, $user_id]);
$row = $check->fetch();
if (!$row) json_error('Review not found.', 404);

// Use the server-known spot_id, NOT anything the client might have sent
$spot_id      = $row['spot_id'];
$old_photo_url = $row['photo_url'];

// Handle photo: keep existing, replace with new upload, or remove
// ... (same MIME/size validation logic as create) ...

// UPDATE review + recompute aggregate -- in one transaction
$pdo->beginTransaction();
    $pdo->prepare("UPDATE reviews SET rating = ?, body = ?, photo_url = ? WHERE id = ?")
        ->execute([$rating, $body, $new_photo_url, $review_id]);

    $pdo->prepare("
        UPDATE spots SET
            rating        = (SELECT ROUND(AVG(rating), 1) FROM reviews WHERE spot_id = ?),
            reviews_count = (SELECT COUNT(*) FROM reviews WHERE spot_id = ?)
        WHERE id = ?
    ")->execute([$spot_id, $spot_id, $spot_id]);
$pdo->commit();

// Return updated totals for immediate UI refresh
$new = $pdo->prepare('SELECT rating, reviews_count FROM spots WHERE id = ?');
$new->execute([$spot_id]);
$updated = $new->fetch();

json_success([
    'review_id'     => $review_id,
    'new_rating'    => (float) $updated['rating'],
    'reviews_count' => (int) $updated['reviews_count'],
], 'Review updated.');
```

---

### 8d. DELETE a Review

**User action:** Clicks "Delete" → confirms in the dialog → review disappears

#### JS call
```javascript
// Delete uses plain JSON body (no file upload needed)
await Api.post('reviews/delete.php', { review_id: 14 });
```

#### Server (api/reviews/delete.php)
```php
require_login();
$payload   = read_json_body();   // reads raw JSON from the request body
$review_id = clean_int($payload['review_id'], 1);
$user_id   = $_SESSION['user_id'];

// Ownership check -- 404 not 403 (ID enumeration prevention)
$check->execute([$review_id, $user_id]);
$row = $check->fetch();
if (!$row) json_error('Review not found.', 404);

$spot_id   = $row['spot_id'];
$photo_url = $row['photo_url'];

// If the review had a photo, delete the file from disk first
if ($photo_url && file_exists(__DIR__ . '/../../' . $photo_url)) {
    unlink(__DIR__ . '/../../' . $photo_url);
}

// DELETE review + recompute aggregate -- atomic transaction
$pdo->beginTransaction();

    $pdo->prepare("DELETE FROM reviews WHERE id = ?")->execute([$review_id]);

    // COALESCE handles the edge case where this was the LAST review
    // Without COALESCE: AVG() on an empty set returns NULL, so spot.rating becomes NULL
    // With COALESCE: it falls back to 0.0 when there are no more reviews
    $pdo->prepare("
        UPDATE spots SET
            rating = COALESCE(
                (SELECT ROUND(AVG(rating), 1) FROM reviews WHERE spot_id = ?),
                0.0
            ),
            reviews_count = (SELECT COUNT(*) FROM reviews WHERE spot_id = ?)
        WHERE id = ?
    ")->execute([$spot_id, $spot_id, $spot_id]);

$pdo->commit();

json_success([
    'review_id'     => $review_id,
    'new_rating'    => 0.0,
    'reviews_count' => 0,
], 'Review deleted.');
```

---

## 9. Use Case 6: Plan a Trip (Booking) — Full CRUD

**Page:** `plan.html`

### 9a. Validate a Promo Code

**User action:** Types "TARA10" in the promo field → clicks "Apply"

#### JS call
```javascript
const data = await Api.post('promos/validate.php', { code: 'TARA10' });
// data = { code: 'TARA10', discount_type: 'percent', discount_value: 10, label: '10% off' }
// Frontend ONLY uses this for display ("You saved ₱285!")
// The server independently validates and applies the promo on final submit
```

#### Server (api/promos/validate.php)
```php
$payload = read_json_body();
$code = strtoupper(trim($payload['code']));

// Format check before hitting the database
if (!preg_match('/^[A-Z0-9]{3,20}$/', $code)) {
    json_error('Invalid promo code format.', 400);
}

// Query: only valid if active AND not past expiry date
$stmt = $pdo->prepare("
    SELECT code, type, value, label, expires_at
    FROM promos
    WHERE code = ?
      AND is_active = 1
      AND (expires_at IS NULL OR expires_at >= CURDATE())
    LIMIT 1
");
$stmt->execute([$code]);
$promo = $stmt->fetch();

if (!$promo) json_error('Promo code not found or expired.', 404);

json_success([
    'code'           => $promo['code'],
    'discount_type'  => $promo['type'],           // 'percent' or 'fixed'
    'discount_value' => (int) $promo['value'],    // e.g. 10 for TARA10 (means 10%)
    'label'          => $promo['label'],           // e.g. "10% off any tour"
]);
```

> **Security note:** The frontend receives the discount info for UI display purposes only. When the user actually submits the booking, the server re-validates the code independently and recomputes the discount from DB values. The client's displayed amount is ignored.

---

### 9b. Create a Booking

**User action:** Completes the full wizard → clicks "Confirm Booking"

#### JS call
```javascript
await Api.post('bookings/create.php', {
    tour_id:    'hundred-islands',
    date:       '2026-07-15',
    time:       '8:00 AM',
    adults:     2,
    children:   1,
    infants:    0,
    addon_ids:  ['snorkel', 'lunch'],
    promo_code: 'TARA10',
    name:       'Carlo Reyes',
    email:      'carlo@example.com',
    phone:      '+63 917 234 5678',
    requests:   'Window seat please.'
    // Notice: NO 'total' field is sent. The client never dictates a price.
});
// Response: { ref: 'TPG-AB12CD', total: 2565, discount: 285, subtotal: 2850, guests: 3 }
```

#### Server (api/bookings/create.php) — Server-Side Price Computation

```php
// NOTE: Booking is allowed for guests -- no require_login() call
$user_id = $_SESSION['user_id'] ?? null;   // null for guests, integer for logged-in users

// 1. Parse and clean all inputs
$tour_id  = clean_str($payload['tour_id']);
$date     = clean_str($payload['date']);          // '2026-07-15'
$time     = clean_str($payload['time']);          // '8:00 AM'
$adults   = clean_int($payload['adults'],   1, 20);
$children = clean_int($payload['children'] ?? 0, 0, 20);
$infants  = clean_int($payload['infants']  ?? 0, 0, 20);
$addon_ids = is_array($payload['addon_ids'] ?? null) ? $payload['addon_ids'] : [];
$promo    = strtoupper(trim($payload['promo_code'] ?? ''));
$name     = clean_str($payload['name']);
$email    = clean_str($payload['email']);

// 2. Validate the booking date (must be at least tomorrow)
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $date)) {
    json_error('Invalid date format. Expected YYYY-MM-DD.', 400);
}
if (strtotime($date) < strtotime('+1 day midnight')) {
    json_error('Tours must be booked at least one day in advance.', 400);
}

// 3. Validate time slot against whitelist (not user string)
$allowed_times = ['6:00 AM', '8:00 AM', '1:00 PM'];
if (!in_array($time, $allowed_times, true)) json_error('Invalid time slot.', 400);

// 4. Look up tour price from DB -- client-supplied price is never read
$tour_stmt = $pdo->prepare("SELECT id, name, price, image, location FROM tours WHERE id = ? LIMIT 1");
$tour_stmt->execute([$tour_id]);
$tour = $tour_stmt->fetch();
if (!$tour) json_error('Tour not found.', 404);
// $tour = ['id' => 'hundred-islands', 'name' => 'Hundred Islands', 'price' => 600, ...]

// 5. Look up real add-on prices from DB (also validates each addon_id is real)
$addon_rows = [];
if ($addon_ids) {
    $addon_ids = array_filter(array_map('clean_str', $addon_ids), 'valid_slug');
    if ($addon_ids) {
        $placeholders = implode(',', array_fill(0, count($addon_ids), '?'));
        $a_stmt = $pdo->prepare("SELECT id, name, price FROM addons WHERE id IN ($placeholders)");
        $a_stmt->execute($addon_ids);
        $addon_rows = $a_stmt->fetchAll();
        // $addon_rows = [['id'=>'snorkel','name'=>'Snorkeling Kit','price'=>200], ['id'=>'lunch','price'=>150]]
    }
}

// 6. Validate promo code independently on submit (UI already checked but server checks again)
$promo_row = null;
if ($promo !== '') {
    $p_stmt = $pdo->prepare("
        SELECT code, type, value
        FROM promos
        WHERE code = ? AND is_active = 1 AND (expires_at IS NULL OR expires_at >= CURDATE())
        LIMIT 1
    ");
    $p_stmt->execute([$promo]);
    $promo_row = $p_stmt->fetch();
    // Invalid or expired promo is silently dropped -- booking continues at full price
    // This matches the UX of most booking platforms
}

// 7. SERVER-SIDE PRICE COMPUTATION (the most important security feature)
// The client's displayed total is COMPLETELY IGNORED
$guests   = $adults + $children;                  // infants do not pay
$subtotal = (int) $tour['price'] * $guests;       // 600 * 3 = 1800
foreach ($addon_rows as $a) {
    $subtotal += (int) $a['price'] * $guests;     // (200+150) * 3 = 1050
}
// subtotal = 2850

$discount = 0;
if ($promo_row) {
    if ($promo_row['type'] === 'percent') {
        $discount = (int) round($subtotal * ((int)$promo_row['value']) / 100);
        // TARA10 = 10%: 2850 * 10 / 100 = 285
    } else {  // fixed amount
        $discount = min((int) $promo_row['value'], $subtotal);  // can't discount more than subtotal
    }
}
$total = max(0, $subtotal - $discount);           // 2850 - 285 = 2565
// If user somehow sent total=1 in their request -- it was never read. $total = 2565.

// 8. Generate a cryptographically random booking reference
$reference = 'TPG-' . strtoupper(substr(bin2hex(random_bytes(4)), 0, 6));
// e.g. 'TPG-AB12CD'  -- shown in the success modal and booking history

// 9. INSERT booking row + link add-ons -- ONE ATOMIC TRANSACTION
$pdo->beginTransaction();
try {
    $ins = $pdo->prepare("
        INSERT INTO bookings (
            reference, user_id, tour_id, tour_date, tour_time,
            adults, children, infants,
            promo_code, discount, total, status,
            contact_name, contact_email, contact_phone, requests, booked_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'upcoming', ?, ?, ?, ?, NOW())
    ");
    $ins->execute([
        $reference, $user_id, $tour_id, $date, $time,
        $adults, $children, $infants,
        $promo_row['code'] ?? null, $discount, $total,
        $name, $email, $phone, $requests
    ]);
    $booking_id = (int) $pdo->lastInsertId();

    // Link add-ons with price LOCKED at the time of booking
    // If add-on prices change in the future, existing bookings keep the original price
    foreach ($addon_rows as $a) {
        $ba = $pdo->prepare("INSERT INTO booking_addons (booking_id, addon_id, price_charged) VALUES (?, ?, ?)");
        $ba->execute([$booking_id, $a['id'], $a['price']]);
    }

    $pdo->commit();
} catch (PDOException $e) {
    $pdo->rollBack();
    throw $e;
}

// Note: API returns 'ref' (what plan.html expects), DB column is 'reference'
json_success([
    'ref'      => $reference,    // 'TPG-AB12CD' -- shown in the modal
    'booking_id' => $booking_id,
    'tour_name' => $tour['name'],
    'total'    => $total,        // 2565 -- the server-computed number
    'subtotal' => $subtotal,     // 2850
    'discount' => $discount,     // 285
    'guests'   => $guests,       // 3
    'email'    => $email,
], 'Booking confirmed.');
```

---

### 9c. Read Bookings (Profile Page)

**User action:** Opens `profile.html` → booking history renders.

#### JS call
```javascript
const data = await Api.get('bookings/list.php');
// data = { bookings: [ { id, ref, tour_name, tour_date, total, status, addons: [...] }, ... ] }
renderBookingCards(data.bookings);
```

#### Server (api/bookings/list.php)
```php
require_login();
$user_id = $_SESSION['user_id'];

// QUERY 1: All bookings for this user + JOIN tour info
$b_stmt = $pdo->prepare("
    SELECT
        b.id,
        b.reference AS ref,          -- alias 'ref' matches what JS expects
        b.tour_id, b.tour_date, b.tour_time,
        b.adults, b.children, b.infants,
        b.promo_code, b.discount, b.total, b.status,
        b.contact_name  AS name,
        b.booked_at     AS created_at,
        b.cancelled_at,
        t.name     AS tour_name,
        t.image    AS tour_image,
        t.location AS tour_location
    FROM bookings b
    INNER JOIN tours t ON t.id = b.tour_id
    WHERE b.user_id = ?
    ORDER BY b.booked_at DESC
");
$b_stmt->execute([$user_id]);
$bookings = $b_stmt->fetchAll();

if (!$bookings) {
    json_success(['bookings' => []]);   // empty but valid response
}

// QUERY 2: All add-ons for all bookings in one batch (same N+1 avoidance as spots)
$ids = array_map(fn($b) => $b['id'], $bookings);
$placeholders = implode(',', array_fill(0, count($ids), '?'));

$a_stmt = $pdo->prepare("
    SELECT ba.booking_id, ba.addon_id, a.name, ba.price_charged AS price
    FROM booking_addons ba
    INNER JOIN addons a ON a.id = ba.addon_id
    WHERE ba.booking_id IN ($placeholders)
");
$a_stmt->execute($ids);

$addons_by_booking = [];
foreach ($a_stmt->fetchAll() as $a) {
    $a['price'] = (int) $a['price'];
    $addons_by_booking[$a['booking_id']][] = $a;
}

// Stitch add-ons onto each booking + cast numeric strings to numbers
foreach ($bookings as &$b) {
    $b['adults']   = (int) $b['adults'];
    $b['children'] = (int) $b['children'];
    $b['discount'] = (int) $b['discount'];
    $b['total']    = (int) $b['total'];
    $b['addons']   = $addons_by_booking[$b['id']] ?? [];
}
unset($b);

json_success(['bookings' => $bookings]);
```

---

### 9d. Update a Booking

**User action:** Clicks "Edit" on an upcoming booking → changes guest count → Save

#### Server (api/bookings/update.php)
```php
require_login();
$user_id    = $_SESSION['user_id'];
$booking_id = clean_int($payload['booking_id'], 1);
$adults     = clean_int($payload['adults'], 1, 20);
$children   = clean_int($payload['children'] ?? 0, 0, 20);

// 1. Verify booking belongs to THIS user AND is still upcoming (editable)
$check = $pdo->prepare("
    SELECT b.id, b.status, b.tour_id, b.promo_code, t.price AS tour_price
    FROM bookings b
    JOIN tours t ON t.id = b.tour_id
    WHERE b.id = ? AND b.user_id = ?
    LIMIT 1
");
$check->execute([$booking_id, $user_id]);
$booking = $check->fetch();

if (!$booking)                         json_error('Booking not found.', 404);
if ($booking['status'] !== 'upcoming') json_error('Only upcoming bookings can be edited.', 400);

// 2. Re-fetch add-on prices already linked to this booking
$a_stmt = $pdo->prepare("SELECT price_charged FROM booking_addons WHERE booking_id = ?");
$a_stmt->execute([$booking_id]);
$addon_prices = $a_stmt->fetchAll(PDO::FETCH_COLUMN);
// e.g. [200, 150]  -- the prices locked in at original booking time

// 3. Get promo info if one was used
$promo_row = null;
if ($booking['promo_code']) {
    $p_stmt = $pdo->prepare("SELECT type, value FROM promos WHERE code = ?");
    $p_stmt->execute([$booking['promo_code']]);
    $promo_row = $p_stmt->fetch();
}

// 4. RECALCULATE total using DB prices and new guest counts
$guests   = $adults + $children;
$subtotal = (int) $booking['tour_price'] * $guests;
foreach ($addon_prices as $ap) { $subtotal += (int) $ap * $guests; }

$discount = 0;
if ($promo_row) {
    if ($promo_row['type'] === 'percent') {
        $discount = (int) round($subtotal * ((int)$promo_row['value']) / 100);
    } else {
        $discount = min((int) $promo_row['value'], $subtotal);
    }
}
$total = max(0, $subtotal - $discount);

// 5. Update the booking record
$pdo->prepare("
    UPDATE bookings
    SET adults = ?, children = ?, infants = ?,
        discount = ?, total = ?,
        contact_name = ?, contact_phone = ?, requests = ?
    WHERE id = ?
")->execute([$adults, $children, $infants, $discount, $total, $contact_name, $contact_phone, $requests, $booking_id]);

json_success(['booking_id' => $booking_id, 'total' => $total], 'Booking updated successfully.');
```

---

### 9e. Cancel a Booking (Soft Delete)

**User action:** Clicks "Cancel Booking" — status changes, the row stays in the DB.

```php
require_login();
$booking_id = clean_int(read_json_body()['booking_id'], 1);
$user_id    = $_SESSION['user_id'];

// Ownership + status check (404 not 403 for enumeration prevention)
$check->execute([$booking_id, $user_id]);
$row = $check->fetch();
if (!$row)                           json_error('Booking not found.', 404);
if ($row['status'] === 'cancelled')  json_error('Booking already cancelled.', 409);
if ($row['status'] === 'completed')  json_error('Cannot cancel a completed tour.', 400);

// SOFT DELETE: only update the status field + stamp the timestamp
$pdo->prepare("
    UPDATE bookings
    SET status = 'cancelled', cancelled_at = NOW()
    WHERE id = ?
")->execute([$booking_id]);

json_success(['booking_id' => $booking_id], 'Booking cancelled.');
// The row still EXISTS in the database -- it is just marked as cancelled
// Upcoming and completed bookings are audit records and cannot be hard-deleted
```

---

### 9f. Delete a Booking (Hard Delete)

**User action:** On a cancelled booking, clicks "Remove from History." Only cancelled bookings can be permanently deleted.

```php
require_login();
$booking_id = clean_int(read_json_body()['booking_id'], 1);
$user_id    = $_SESSION['user_id'];

$check->execute([$booking_id, $user_id]);
$row = $check->fetch();
if (!$row) json_error('Booking not found.', 404);

// Business rule: only 'cancelled' bookings can be hard-deleted
if ($row['status'] !== 'cancelled') {
    json_error('Only cancelled bookings can be permanently deleted.', 400);
}

$pdo->beginTransaction();
    // Delete add-ons first (explicit, or rely on ON DELETE CASCADE in schema)
    $pdo->prepare("DELETE FROM booking_addons WHERE booking_id = ?")->execute([$booking_id]);
    // Then delete the booking row itself
    $pdo->prepare("DELETE FROM bookings WHERE id = ?")->execute([$booking_id]);
$pdo->commit();

json_success(['booking_id' => $booking_id], 'Booking permanently deleted.');
```

---

## 10. Use Case 7: Edit Profile & Change Password

**Page:** `profile.html`
**User action:** Updates name/city/bio → optionally fills in password fields → Save

#### JS call
```javascript
await Api.post('profile/update.php', {
    first_name: 'Carlo',
    last_name:  'Santos',
    email:      'carlo.s@example.com',
    phone:      '+63 917 000 0001',
    city:       'Dagupan City, Pangasinan',
    bio:        'Proud Pangasinanon explorer.',
    // Only include these two fields if the user wants to change their password:
    current_password: 'oldPass123',
    new_password:     'newPass456',
});
```

#### Server (api/profile/update.php)
```php
require_login();
$user_id = $_SESSION['user_id'];
$payload = read_json_body();

// Clean all standard fields
$first_name = clean_str($payload['first_name'] ?? '');
$last_name  = clean_str($payload['last_name']  ?? '');
$email      = clean_str($payload['email']      ?? '');
$phone      = clean_str($payload['phone']      ?? '');
$city       = clean_str($payload['city']       ?? '');
$bio        = clean_str($payload['bio']        ?? '', 500);

// Validate
if (mb_strlen($first_name) < 2) json_error('First name too short.', 400);
if (!valid_email($email))        json_error('Invalid email address.', 400);

// Email uniqueness: exclude the current user's OWN row from the duplicate check
$dup = $pdo->prepare("SELECT 1 FROM users WHERE email = ? AND id != ? LIMIT 1");
$dup->execute([$email, $user_id]);
if ($dup->fetchColumn()) json_error('This email is already used by another account.', 409);

// Optional password change
$current_pw = $payload['current_password'] ?? '';
$new_pw     = $payload['new_password']     ?? '';
$new_hash   = null;

if ($current_pw !== '' || $new_pw !== '') {
    // Both fields must be provided if either is present
    if ($current_pw === '' || $new_pw === '') {
        json_error('Both current and new passwords are required.', 400);
    }
    if (strlen($new_pw) < 8) json_error('New password must be at least 8 characters.', 400);
    if ($new_pw === $current_pw) json_error('New password must be different from current.', 400);

    // Verify current password using constant-time comparison
    $pw_stmt = $pdo->prepare("SELECT password_hash FROM users WHERE id = ?");
    $pw_stmt->execute([$user_id]);
    $row = $pw_stmt->fetch();
    if (!$row || !password_verify($current_pw, $row['password_hash'])) {
        json_error('Current password is incorrect.', 'wrong_password', 401);
    }

    $new_hash = password_hash($new_pw, PASSWORD_DEFAULT);
}

// Dynamically build UPDATE SQL -- only include password_hash column if changing it
$sql    = "UPDATE users SET first_name=?, last_name=?, email=?, phone=?, city=?, bio=?";
$params = [$first_name, $last_name, $email, $phone, $city, $bio];

if ($new_hash !== null) {
    $sql    .= ", password_hash=?";
    $params[] = $new_hash;
}

$sql    .= " WHERE id=?";
$params[] = $user_id;

$pdo->beginTransaction();
    $pdo->prepare($sql)->execute($params);
$pdo->commit();

$password_changed = ($new_hash !== null);
json_success([
    'user'             => ['id' => (int)$user_id, 'first_name' => $first_name, ...],
    'password_changed' => $password_changed,
], $password_changed ? 'Profile and password updated.' : 'Profile updated.');
```

---

## 11. Use Case 8: Contact Form

**Page:** `contact.html`
**Special features:** Honeypot anti-spam field + IP-based rate limiting.

#### JS call
```javascript
await Api.post('contact/submit.php', {
    fname:   'John',
    lname:   'Doe',
    email:   'john@example.com',
    subject: 'tour',
    message: 'I want to book the Hundred Islands tour for my family.',
    website: '',    // HONEYPOT FIELD: hidden from real users via CSS (position: absolute; left: -9999px)
                    // Real users never see or interact with this field
                    // Automated bots fill every field they find, including this one
});
```

#### Server (api/contact/submit.php)
```php
$payload = read_json_body();

// 1. HONEYPOT CHECK -- run this FIRST, before any other validation
// Bots that auto-fill forms will fill the hidden 'website' field
// We silently return success so the bot thinks it worked and doesn't retry
if (!empty($payload['website'])) {
    json_success(['stored' => false], 'Thanks for your message.');
    // exit() is called inside json_success -- bot is done
}

// 2. Standard field validation
$first_name = clean_str($payload['fname']);
$last_name  = clean_str($payload['lname']);
$email      = clean_str($payload['email']);
$subject    = clean_str($payload['subject']);
$message    = clean_str($payload['message']);

if (mb_strlen($first_name) < 2) json_error('First name must be 2-50 characters.', 400);
if (!valid_email($email)) json_error('Please enter a valid email address.', 400);
if (mb_strlen($message) < 10)   json_error('Message must be at least 10 characters.', 400);
if (mb_strlen($message) > 2000) json_error('Message cannot exceed 2000 characters.', 400);

$allowed_subjects = ['tour', 'support', 'partnership', 'other'];
if (!in_array($subject, $allowed_subjects, true)) {
    json_error('Invalid subject category.', 400);
}

// 3. IP-BASED RATE LIMITING: max 5 messages per IP address per hour
$ip = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';

$rate_stmt = $pdo->prepare("
    SELECT COUNT(*) FROM contact_messages
    WHERE ip_address = ?
      AND submitted_at >= DATE_SUB(NOW(), INTERVAL 1 HOUR)
");
$rate_stmt->execute([$ip]);
if ((int) $rate_stmt->fetchColumn() >= 5) {
    json_error('Too many messages. Please try again in an hour.', 'rate_limited', 429);
    // HTTP 429 Too Many Requests
}

// 4. INSERT into contact_messages table
$ins = $pdo->prepare("
    INSERT INTO contact_messages
        (first_name, last_name, email, subject, message, ip_address, submitted_at)
    VALUES (?, ?, ?, ?, ?, ?, NOW())
");
$ins->execute([$first_name, $last_name, $email, $subject, $message, $ip]);

json_success([
    'stored' => true,
    'id'     => (int) $pdo->lastInsertId(),
], 'Message received. Our team will respond within 24 hours.');
```

---

## 12. Use Case 9: Logout

**User action:** Clicks "Logout" in the navbar.

#### JS call
```javascript
await Api.post('auth/logout.php', {});
window.location.href = 'home.html';    // redirect to home after logout
```

#### Server (api/auth/logout.php)
```php
// Step 1: Clear all session data from PHP memory
$_SESSION = [];

// Step 2: Expire the browser-side PHPSESSID cookie
// Setting expiry to the past tells the browser to delete the cookie immediately
if (ini_get('session.use_cookies')) {
    $params = session_get_cookie_params();
    setcookie(
        session_name(),
        '',
        time() - 42000,    // past timestamp = delete the cookie
        $params['path'],
        $params['domain'],
        $params['secure'],
        $params['httponly']
    );
}

// Step 3: Destroy the server-side session file/storage
session_destroy();

json_success(null, 'Logged out.');
// After this: any subsequent API call to a protected endpoint
// will call require_login(), find no session, and return HTTP 401
```

> **All three steps are necessary for a complete logout:**
> 1. `$_SESSION = []` — clears the in-memory session data for this request
> 2. `setcookie(..., time()-42000)` — tells the browser to delete the `PHPSESSID` cookie
> 3. `session_destroy()` — removes the session file from the server's disk
>
> Skipping any one of these leaves a security window where a stale session or cookie could be reused.

---

## 13. Complete File Map Reference

```
tara-pangasinan/
|
+-- config/
|   +-- database.php           <- DB credentials (not tracked by git)
|
+-- includes/                  <- Shared PHP helpers (required by every endpoint)
|   +-- db.php                 <- PDO singleton: connects once per request, reuses $pdo
|   +-- session.php            <- session_start() + is_logged_in() + current_user_id()
|   +-- auth.php               <- require_login() guard function
|   +-- response.php           <- json_success(), json_error(), read_json_body()
|   +-- validation.php         <- clean_str(), clean_int(), valid_email(), require_fields()
|
+-- api/                       <- All back-end PHP endpoints
|   +-- auth/
|   |   +-- register.php       <- POST: create account + auto-login
|   |   +-- login.php          <- POST: verify credentials + start session
|   |   +-- logout.php         <- POST: 3-step session destroy
|   |   +-- session.php        <- GET: return current login state (called on every page load)
|   |
|   +-- spots/
|   |   +-- list.php           <- GET: all spots with filter + sort + search (5 queries)
|   |   +-- get.php            <- GET: single spot detail by id
|   |   +-- tours.php          <- GET: tours + addons for the booking wizard
|   |
|   +-- reviews/
|   |   +-- create.php         <- POST: create review + optional photo upload (auth required)
|   |   +-- list.php           <- GET: paginated reviews for a spot (public, no auth)
|   |   +-- update.php         <- POST: edit own review (ownership check + transaction)
|   |   +-- delete.php         <- POST: delete own review + cleanup uploaded photo file
|   |
|   +-- bookings/
|   |   +-- create.php         <- POST: create booking (server-side pricing, never trusts client total)
|   |   +-- list.php           <- GET: user's booking history + addons joined (2 queries)
|   |   +-- update.php         <- POST: edit upcoming booking, recalculates total from DB
|   |   +-- cancel.php         <- POST: soft-delete (status -> 'cancelled', row stays)
|   |   +-- delete.php         <- POST: hard-delete (only allowed when status='cancelled')
|   |
|   +-- saved/
|   |   +-- toggle.php         <- POST: save/unsave with optimistic UI support
|   |   +-- list.php           <- GET: list all saved spots for current user
|   |
|   +-- promos/
|   |   +-- validate.php       <- POST: check promo code validity and return discount info
|   |
|   +-- profile/
|   |   +-- get.php            <- GET: return profile data (never returns password hash)
|   |   +-- update.php         <- POST: update profile + optional constant-time password change
|   |
|   +-- contact/
|       +-- submit.php         <- POST: contact form (honeypot + IP rate limit)
|
+-- js/
|   +-- api.js                 <- window.Api.get() and window.Api.post() -- all AJAX goes here
|   +-- main.js                <- All page logic (56KB, one file handles all pages)
|   +-- components.js          <- Shared UI component helpers
|   +-- update-reviews.js      <- Review form patching helper
|
+-- css/                       <- Vanilla CSS only, no frameworks or preprocessors
+-- assets/                    <- Images, icons, review photos (uploaded at runtime)
+-- sql/                       <- schema.sql, seed.php, seed-lookups.sql
+-- docs/                      <- This document and related documentation
|
+-- [HTML Pages]               <- Static HTML, loaded by the browser
    +-- index.html             <- Splash screen / redirect to home
    +-- home.html              <- Landing page with featured spots
    +-- explore.html           <- Full catalog: filter, sort, search
    +-- details.html           <- Spot details page + Reviews CRUD
    +-- map.html               <- Interactive Leaflet.js map with markers
    +-- plan.html              <- Booking wizard (complex CRUD demo)
    +-- saved.html             <- User's saved/favorited spots list
    +-- profile.html           <- Profile editor + booking history
    +-- login.html             <- Login form
    +-- register.html          <- Registration form
    +-- contact.html           <- Contact form (honeypot + rate limit)
    +-- about.html             <- Static about/team page
```

---

> **How to use this document:** Read each use case from top to bottom. Every flow shows the user action, the exact JavaScript call, the PHP file that handles it, the SQL that runs on MySQL, and the JSON response that comes back. If you can trace any single flow from click to database and back to the screen, you understand the complete full-stack system.
