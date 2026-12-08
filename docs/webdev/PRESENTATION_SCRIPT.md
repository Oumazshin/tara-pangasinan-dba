# Tara Pangasinan - Presentation Script & Defense Guide

This is your complete script for the presentation. It covers the four required areas and interleaves the "Live Demo" with the "Explanation of Key Features" to keep the presentation engaging. 

**Pro-Tip before you start:** Talk *while* you click. Don't wait for a page to load in silence. Practice the timing so your explanation matches what's happening on the screen.

---

## 1. The Presentation Script (10-12 Minutes)

### Part 1: Overview of the System (1.5 Minutes)
*(Have `home.html` open on the screen, but don't click anything yet.)*

**You:** "Good morning, panel. We are Group 5. Pangasinan is a major tourist hub, drawing over a million visitors a year to places like the Hundred Islands and Patar Beach. However, finding reliable information, reading genuine reviews, and booking tours is currently a fragmented experience spread across social media and various blogs."

**You:** "Our proposed solution is **Tara Pangasinan**. It is a consolidated tourism web application that allows travelers to explore destinations, read and post reviews, and book tours in one seamless flow. We built this entirely using the required course stack: HTML, CSS, Vanilla JavaScript, PHP with PDO, and MySQL. We did not use any external frameworks like React, Laravel, or Bootstrap. Every feature you see was built from scratch."

### Part 2: Live Demonstration & Key Features (7-8 Minutes)
*(This is where you combine the demo and the technical explanation.)*

**A. Homepage & Catalog (1 min)**
*(Scroll down the homepage slowly, then click on 'Explore' in the navbar.)*
**You:** "Here on our catalog page, we pull spot data dynamically using an AJAX `GET` request. Even though each spot has multiple images, activities, and tips, our PHP backend (`api/spots/list.php`) optimizes the database queries. Instead of looping and causing an N+1 query problem, we use SQL `IN` clauses to fetch everything in exactly 5 queries, no matter how many spots are added."
*(Demonstrate the Category filter or the Search bar briefly.)*

**B. Reviews — Full CRUD (2.5 mins)**
*(Click on 'Hundred Islands' to open the details page.)*
**You:** "I'll log in to our demo account to show you the full CRUD operations on our Reviews system."
*(Log in. Go back to Hundred Islands.)*
**You (Create):** "First, I'll post a review. When I submit, PHP validates my input and saves it. Crucially, it recomputes the spot's average rating in the same database transaction. Notice the star rating on the sidebar just updated instantly."
**You (Read):** *(Scroll to the review you just posted.)* "The reviews load dynamically via AJAX. The server joins the `users` table, so if a user changes their name, their old reviews will always show their current name."
**You (Update):** *(Click 'Edit' on your review, change the text/stars, and save.)* "I can update my review. The backend checks my session ID against the review's owner to ensure I can only edit my own posts."
**You (Delete):** *(Click 'Delete' on the review.)* "Finally, when I delete the review, the server safely removes it and recalibrates the spot's average rating, handling edge cases like falling back to zero if it's the last review."

**C. The Booking Wizard — Complex CRUD (3 mins)**
*(Click 'Plan a Trip' from the navbar. Select a tour and pick dates.)*
**You:** "Now for our most complex feature: Tour Bookings. I'll select a tour and add some guests and add-ons."
*(Type `TARA10` in the promo code box and apply it.)*
**You:** "When I apply a promo code, the frontend shows the discount, but this is just for display. Let me complete the booking."
*(Click 'Confirm Booking'.)*
**You:** "That was the **Create** operation. The most important security feature here is 'Server-Side Total Enforcement'. Our PHP endpoint ignores whatever total the browser sends. It fetches the tour and add-on prices directly from the database, applies the promo logically on the server, and calculates the final price. This prevents malicious users from changing the price via browser developer tools."

**D. Profile & Booking Management (1 min)**
*(Go to the 'Profile' page. Point to the new booking.)*
**You:** "Here is the **Read** operation for bookings. I can see my upcoming trips."
*(Click 'Edit' on the upcoming booking, change the guest count, and save.)*
**You:** "This is the **Update** operation. The server recalculates the total based on the new guest count."
*(Click 'Cancel Booking' on that trip.)*
**You:** "For deletion, we implement a 'Soft Delete' for cancellations. The status changes to 'cancelled', but the record stays in the database for auditing. Only cancelled bookings can be hard-deleted from the system." *(Click 'Remove from History' to show the hard delete.)*

### Part 3: Reflection on Lessons Learned (1.5 Minutes)
*(Return to the Homepage and leave it on screen.)*

**You:** "To wrap up, building this from scratch taught us three major technical lessons:"
1. **"Defense in Depth is crucial."** "We learned not to trust the client. We do form validation in JavaScript for a good user experience, but we strictly re-validate everything in PHP, and enforce constraints (like `UNIQUE` emails) in MySQL."
2. **"Prepared Statements are mandatory."** "We used PDO prepared statements for every single database interaction. By separating the SQL structure from the user data, we made SQL injection impossible."
3. **"Database Normalization pays off."** "By splitting our data into 14 relational tables with proper foreign keys, features like filtering spots or attaching add-ons to bookings became much easier and safer to manage."

**You:** "That concludes our demonstration. We are ready for your questions."

---

## 2. Essential Knowledge & Defense Tips

Keep these concepts in mind; they are the core of why your system is built well.

*   **Server-Side vs. Client-Side Validation:** Client-side (JavaScript) is for UX (telling the user they missed a field). Server-side (PHP) is for security (preventing bad data from entering the database). You **must** have server-side validation.
*   **Transactions:** Used in Reviews and Bookings. A transaction means "do all these SQL queries, or do none of them." If updating a review succeeds but recalculating the average rating fails, the transaction rolls back so the database doesn't get out of sync.
*   **Soft Delete:** When a user cancels a booking, you don't run `DELETE FROM`. You `UPDATE status = 'cancelled'`. This is a soft delete, keeping the financial record intact.
*   **Session Management:** Your PHP session (`$_SESSION`) only stores the `user_id`. It doesn't store the user's name or email. Why? If they change their name in their profile, storing it in the DB ensures the next page load fetches the fresh, correct name.
*   **Password Hashing:** You use `password_hash()` (bcrypt). This makes it impossible for even the database administrator to see the users' passwords. You verify it during login using `password_verify()`.

---

## 3. Possible Q&A from the Panel

**Q: Why didn't you use a framework like React, Bootstrap, or Laravel?**
**A:** "The project requirements specified using the core web technologies: plain HTML, CSS, JavaScript, PHP, and MySQL. We wanted to demonstrate our fundamental understanding of these languages. Because we didn't use frameworks, we had to manually handle routing via AJAX, build our own CSS grid layouts, and write our own database wrapper, which deepened our understanding of how the web actually works."

**Q: How do you protect your database from SQL Injection?**
**A:** "Every database query in our PHP backend uses PDO Prepared Statements. Instead of concatenating variables directly into the SQL string, we use placeholders (`?`). The SQL structure is sent to MySQL first, and the data is sent separately, making it impossible for user input to alter the SQL logic."

**Q: If a user modifies the 'total' price in the HTML before submitting a booking, will they get the tour for free?**
**A:** "No. We implemented Server-Side Total Enforcement. When the `api/bookings/create.php` endpoint receives a booking request, it completely ignores any price sent by the client. It fetches the tour's base price and add-on prices from the database, calculates the subtotal based on the guest count, applies valid promos, and computes the final total strictly on the server."

**Q: What happens if two people try to register with the exact same email at the exact same millisecond?**
**A:** "Our `users` table has a `UNIQUE` constraint on the `email` column. Even if our PHP validation misses the race condition, MySQL will reject the second insert attempt. Our PHP code catches that database error and returns a friendly 'Email already registered' message."

**Q: Why does the Homepage load so fast even with all those images and data points?**
**A:** "We optimized our database queries to avoid the N+1 problem. Instead of querying the database separately for every single spot's activities, gallery, and tips, we fetch all spots first. Then, we gather their IDs and use SQL `IN` clauses to fetch all related activities in one batch, all galleries in one batch, etc. It always takes exactly 5 queries to load the catalog, whether we have 8 spots or 800."

**Q: How do you handle session security?**
**A:** "We use PHP's built-in session management but secure the cookie. We set the `httponly` flag so JavaScript cannot read the session ID (preventing XSS attacks from stealing sessions). We also call `session_regenerate_id(true)` upon login and registration to prevent session fixation attacks."

**Q: Why do you have a hidden 'website' field on your contact form?**
**A:** "That is a honeypot anti-spam technique. It's hidden from real users using CSS (`position: absolute; left: -9999px`). Automated spam bots scan HTML and fill out every input they find. If our PHP script sees that the 'website' field is filled, it knows it's a bot and silently discards the message while returning a fake success response."
