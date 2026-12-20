# FairGo — Live Presentation Demo Script

## Test Accounts (Demo Mode or Firebase Auth)

| Role | Email | Notes |
|---|---|---|
| Passenger | `ali.khan@fairgo.pk` | Default Demo Passenger |
| Driver 1 | `driver1@fairgo.pk` | Usman Tariq — Toyota Corolla GLi (`LEA-4821`) |
| Driver 2 | `driver2@fairgo.pk` | Bilal Ahmed — Suzuki Cultus VXL (`LEB-9104`) |
| Admin | `admin@fairgo.pk` | Admin Sara — Approves drivers & edits pricing |

## Step-by-Step Two-Window Live Demo (3–4 Minutes)

1. **Launch App**
   - Open Chrome window 1 (Passenger) and Chrome window 2 (Driver or Admin) at `http://localhost:<port>`.
   - Highlight the **responsive ~390×844 phone frame**, animated Splash screen, and **Urdu (RTL)** toggle on Onboarding.

2. **Passenger Flow (Window 1)**
   - Tap **Try Demo Mode** → choose **Passenger**.
   - Toggle **Dark Mode** from the top bar to show the dark-filtered OpenStreetMap tiles.
   - Tap **Where are you going?** → select **Emporium Mall** or **Liberty Market**.
   - Show the **OSRM route polyline**, **distance/ETA**, and **Suggested Fair Price**.
   - Adjust the offer using the **+/- PKR 20 stepper** and tap **Request Ride**.
   - Watch incoming driver offers animate in with the **Fair Price Meter (green/amber/red)** and **60s countdown timer**.
   - Tap **Accept** on the best offer. Show the **4-digit Trip PIN**, **Share Trip**, **In-App Chat** quick replies, and **SOS button (Police 15 / Rescue 1122)**.

3. **Driver Flow (Window 2)**
   - Switch to **Driver** role → toggle **Online**.
   - Show nearby ride requests sorted by distance with radius chips (`5 / 8 / 15 km`).
   - Tap **Counter-Offer** to adjust price & ETA, then send.
   - Show **I Have Arrived** → **Verify Trip PIN** → **Complete Trip**.
   - Open the **Earnings Chart (`fl_chart`)** and **Driver Onboarding / Documents** screen.

4. **Value-Add Features (Profile Menu)**
   - Open **Ride History & Receipts** → tap a trip to show itemized receipt.
   - Open **FairGo Wallet & Promos** → redeem promo code `FAIR20` or `UNI50`.
   - Open **Saved Places** → add a custom location.
   - Switch to **Admin Console** → approve/reject a pending driver, inspect SOS/Rides tab, and adjust **Pricing Config** sliders.
