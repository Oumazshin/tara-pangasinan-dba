# User Interface Screenshots

> Captured on 2026-12-13 from the running app (`http://localhost/tara-pangasinan/`) on the freshly built database, in headless Microsoft Edge at 1366 px wide (one view at 390 px for mobile). Every page loaded with no console errors. The logged-in pages use the seeded demo account. Places, towns, figures, ratings, prices and bookings come from the database through the API. Fixed page text, such as the home banner, is static, and so is the weather card on the spot page, a placeholder from the web-development phase.

## 1. Home

![Home page](../screenshots/01-home.png)

The landing page (top part). Further down, the "Explore by District" cards come from `api/locations/districts.php` and the spot cards from `api/spots/list.php` (`v_spot_cards`). The featured banner is static page content.

## 2. Towns (municipality-first navigation)

![Towns and cities page](../screenshots/02-towns.png)

The entry point of the Province → District → Municipality hierarchy. The header totals (48 towns and cities, 6 districts, 3,188,540 people, 1,364 barangays, 14 spots) and each district's line (town count, 2024 population, spot count) are aggregates computed from the database (`v_district_summary`, `v_municipality_directory`). None of them are stored. Each card shows the town's 2024 census population, barangays, and how many spots, delicacies and festivals it has.

## 3. A town: Bolinao

![Bolinao municipality page](../screenshots/03-town-bolinao.png)

`municipality.html?slug=bolinao`. Breadcrumb Pangasinan › 1st District › Bolinao. The fact cards come from `municipalities` and `municipality_populations`; density is computed. Below them are the town's spots, empty-state cards for delicacies and festivals (Bolinao has none yet), things to do (`v_municipality_activities`) and the tours that start there.

## 4. A spot: Patar Beach

![Patar Beach details page](../screenshots/04-spot-patar-beach.png)

`details.html?id=patar-beach`. The rating (4.5 from 4 reviews) is derived from `reviews` by `v_spot_cards`, not stored. The fee comes from `spot_fees` and the activities from `spot_activities`. "Nearby Destinations" lists distances computed by `sp_nearby_spots` / `fn_distance_km`. The weather card is static placeholder text.

## 5. Explore

![Explore page with filters](../screenshots/05-explore.png)

All 14 spots from `api/spots/list.php`. The category chips and the district and town lists are built from that data, so they offer only categories and places that have spots.

## 6. Mobile layout

![Towns page at 390 px](../screenshots/06-towns-mobile.png)

The Towns page at phone width (top of the page).

## 7. Booking a tour

![Plan page, schedule step](../screenshots/07-plan-patar-beach.png)

`plan.html?tour=patar-beach`, signed in. The time slots come from `time_slots` and the price from `tours.price_per_guest`. The server recomputes the total when the booking is submitted, checks capacity under `SELECT … FOR UPDATE`, and stores the unit price as a snapshot.

## 8. Saved spots

![Saved destinations](../screenshots/08-saved.png)

The signed-in user's list from `saved_spots` (a many-to-many junction), read through the API, not from browser storage.

## 9. Account and booking history

![Profile page with booking history](../screenshots/09-profile-bookings.png)

Booking history from `v_booking_details`, with status (`upcoming`, `completed`) driven by the booking state machine. Cancel calls `sp_cancel_booking`, which checks ownership and status in the database.
