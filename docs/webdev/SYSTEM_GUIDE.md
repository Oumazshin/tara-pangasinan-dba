# Tara Pangasinan - System Flow & Presentation Guide

This guide breaks down the Tara Pangasinan system, its features, and the necessary information you need to know for your presentation and defense, mapped directly to your project requirements and grading rubric.

---

## 1. Project Objectives & Core Requirements

Your project is evaluated on how well it demonstrates the required technology stack without relying on external frameworks (no React, no Laravel).

### Front-End (Client-Side)
- **HTML5:** Uses semantic tags (`<header>`, `<section>`, `<article>`) and maintains proper page structure.
- **CSS3:** Ensures a responsive layout (works on mobile, tablet, and desktop), consistent design, and mobile-friendly interface. No Tailwind or Bootstrap—just vanilla CSS.
- **JavaScript (Vanilla):** Handles client-side form validation, interactive components (modals, tabs), and dynamic page behaviors using AJAX (`fetch()`) to communicate with the back-end without reloading the page.

### Back-End (Server-Side)
- **PHP (PDO):** Manages session handling (`$_SESSION`), authentication (login/register), form handling, and CRUD (Create, Read, Update, Delete) processing. Uses prepared statements to prevent SQL injection.
- **MySQL:** A relational database with 14 normalized tables. Ensures proper table relationships (Foreign Keys) and data integrity (UNIQUE constraints, ENUMs).

---

## 2. System Flow & Key Workflows

Understanding the flow of data between the front-end, back-end, and database is crucial. Here are the core workflows you need to present:

### A. Authentication Flow (Login & Register)
- **Register:** User submits form → JS validates (client-side) → AJAX POST to PHP → PHP checks if email exists (server-side validation) → Passwords hashed using `password_hash()` → Inserted into `users` table.
- **Login:** User submits credentials → PHP verifies with `password_verify()` → Starts secure session (`$_SESSION`) → Returns success to JS → JS redirects to the protected page.

### B. Catalog & Details Flow
- **Homepage & Explore:** JS calls `/api/spots/list.php` → PHP queries the `spots` table (joined with gallery, activities, etc.) → Returns JSON → JS dynamically renders the spot cards.
- **Save/Unsave Spots:** User clicks heart icon → AJAX POST toggles the save status in the database. UI updates optimistically.

### C. Reviews System (The Simple CRUD Demo)
This is the clearest way to demonstrate your **CRUD** points for the rubric.
- **Create:** Logged-in user submits a 1-5 star review. PHP validates the input, saves to the database, and recomputes the spot's aggregate average rating within a transaction.
- **Read:** Reviews are fetched and displayed on the spot's details page.
- **Update:** User edits their own review. PHP verifies ownership before updating.
- **Delete:** User deletes their review. PHP removes it and updates the aggregate rating.

### D. Booking Wizard (The Complex CRUD Demo)
- **Plan a Trip (Create):** User selects a tour, dates, add-ons, and applies a promo code. 
  - *Crucial detail:* The front-end shows a total, but when submitted, the **PHP back-end recalculates the total from scratch** using database prices. This prevents users from manipulating prices via browser developer tools.
- **Profile History (Read):** User views their past and upcoming bookings on their profile.
- **Edit Booking (Update):** User modifies guest counts or add-ons. The server recalculates totals and safely updates the `booking_addons` table using transactions.
- **Cancel/Remove (Delete):** User cancels a booking (soft delete/status update). They can only hard-delete a cancelled booking.

---

## 3. Presentation Flow (10-12 Minutes)

Use this structure to ensure you hit all rubric points during the live demo:

### Step 1: Overview of the System (1.5 mins)
- State the problem: Fragmented tourism info in Pangasinan.
- Propose the solution: **Tara Pangasinan**, a consolidated platform for info, reviews, and bookings.
- Emphasize the stack: "Built entirely with HTML, CSS, Vanilla JS, PHP, and MySQL as required."

### Step 2: Live Demonstration & Workflows (7-8 mins)
Walk through the app while explaining the tech behind it:
1. **Show the Homepage:** Mention it fetches data via AJAX and JSON.
2. **Demonstrate Reviews (CRUD 1):** Post a review, edit it, and delete it. Point out how the average rating updates.
3. **Demonstrate Booking (CRUD 2):** Complete a booking. Explain the "Server-Side Total Enforcement" (how PHP calculates the final price, not JS) to show you care about security.
4. **Show Profile & Contact Form:** Briefly show updating profile info and submitting a secure contact form (mention rate limiting and honeypot for spam).

### Step 3: Technical Challenges & Lessons Learned (2 mins)
Reflect on these key points to impress the panel:
- **Normalization:** Explain how splitting data into separate database tables (like `spot_activities` and `spot_gallery`) made the app faster and data easier to manage.
- **Security (Defense in Depth):** Mention preventing SQL injection using **PDO Prepared Statements**, preventing broken pricing via **Server-Side Validation**, and securing passwords with **bcrypt hashing**.
- **Data Consistency:** Briefly mention the challenge of keeping the frontend UI (like localStorage) synced with the backend session source-of-truth.

---

## 4. Final Checklist for Grading (Rubric Alignment)
- [ ] **UI/UX (20%):** Site is responsive and looks professional.
- [ ] **Functionality (25%):** No console errors; all pages load properly.
- [ ] **Database (15%):** Normalized tables, foreign keys, and indexes present.
- [ ] **CRUD (15%):** Reviews and Bookings smoothly demonstrate Create, Read, Update, Delete.
- [ ] **Code Standards (10%):** Clean code, commented PHP endpoints, no inline CSS styles.
- [ ] **Documentation (10%):** ERD, Use Case diagrams, and full testing results included.
- [ ] **Presentation (5%):** Clear delivery following the flow above.
