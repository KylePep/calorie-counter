# CalorieCounter

**A full-stack calorie and nutrition tracker built with Laravel 11, Vue 3 and Inertia.js.**

**Live app:** [calorie-counter.kylepep.dev](https://calorie-counter.kylepep.dev)

> Hosted on a free tier. If the app has been idle, the first page load can take up to a minute while the server wakes up.

CalorieCounter helps you set a daily calorie goal and hit it. It estimates your total daily energy expenditure (TDEE), searches the USDA FoodData Central database or scans a product barcode, and logs what you eat against your goal. It also suggests foods that fit each meal of the day.

---

## Features

- **Goal setting from real formulas.** A TDEE calculator: BMR from the Mifflin-St Jeor equation, multiplied by activity level. Weight-loss goals use fixed daily deficits (−250, −500 and −1000 kcal for 0.5, 1 and 2 lb a week), and any option below a safe minimum (1,200 kcal for women, 1,500 for men) is hidden. You can still enter your own goal.
- **USDA food search.** Search USDA FoodData Central by name, look up a food by ID, or **scan a product barcode** with the phone camera to find it by UPC.
- **Custom foods with photos.** Create your own foods with full nutrient info. Photos are cropped in the browser, then uploaded to Google Cloud Storage.
- **Daily tracking with visual feedback.** Each day's intake is drawn as a grid of 100-calorie squares, and the squares inside your goal range are highlighted. You can see at a glance how much room one food takes up.
- **Macro tracking.** An optional carbohydrate, protein and fat target, with progress bars on the dashboard.
- **Meal-based recommendations.** You split your goal across breakfast, lunch, dinner, snacks and drinks. The app then suggests foods created by other users that fall within 100 calories of each meal's share.
- **Progress over time.** Weigh-ins, a searchable history of past days, and **"carrots"**: personal weight-loss or weight-gain milestones tracked against your latest weigh-in.
- **Timezone-aware days.** A "day" starts and ends in the user's own timezone, not the server's, so late-night meals land on the right date.
- **Installable PWA** with an offline fallback page, and **three color themes**.

## Tech stack

| Layer | Technology |
| --- | --- |
| Backend | PHP 8.3, Laravel 11, Eloquent ORM |
| Frontend | Vue 3 (Composition API), Inertia.js, Tailwind CSS, Vite |
| Routing | Ziggy (Laravel named routes available in Vue) |
| Auth | Laravel Breeze (session-based) |
| Database | PostgreSQL ([Neon](https://neon.com)) |
| File storage | Google Cloud Storage via Flysystem |
| External API | [USDA FoodData Central](https://fdc.nal.usda.gov/api-guide) |
| Client libraries | html5-qrcode (barcode scanning), vue-advanced-cropper, SweetAlert2 |
| Testing | Pest |
| Hosting | Docker on [Render](https://render.com), Cloudflare DNS |

## Architecture

CalorieCounter is a **single Laravel app** rather than a separate frontend and API. Laravel handles routing, authorization, validation and data access. Inertia passes each page's data straight into a Vue component, so there's no separate API layer to maintain. Pages still navigate without full reloads, like a single-page app.

```
Browser (Vue 3 + Inertia)
        │  page visits / form posts
        ▼
Laravel 11 ── controllers ── Eloquent ──► PostgreSQL (Neon)
        │
        ├──► USDA FoodData Central API  (server-side proxy, API key never reaches the browser)
        └──► Google Cloud Storage        (food photos)
```

Data model: each `User` has one `Account` (BMR, goal, macro targets, meal ratios, theme, timezone). A user also has many `CalorieDay`s (daily logs), `FoodItem`s, `WeighIn`s and `Carrot`s (milestones).

## Engineering notes

A few decisions worth calling out:

- **The USDA API is proxied through Laravel.** The browser never sees the API key. For barcode lookups, the server searches by UPC and returns only the exact match from USDA's results.
- **Day boundaries are computed in each user's timezone.** Timestamps are stored in UTC and the current day is worked out in the account's timezone. Otherwise a snack at 11 p.m. in Denver would be logged to the next day.
- **Images are processed before upload.** Photos are cropped on the client, so uploads are small and consistent before they reach cloud storage.
- **Deployment is containerized.** A multi-stage Dockerfile installs Composer dependencies, builds the Vite assets in a Node stage, and ships a slim PHP-FPM and nginx runtime. On start, the container runs migrations and warms Laravel's config, route and view caches.
- **Moving to PostgreSQL meant fixing real portability bugs.** For example, raw SQL that passed a decimal calorie target to an integer column worked before but is rejected by Postgres. The fix was to normalize the value in the query bindings, not to loosen the schema.

## Running locally

**Requirements:** PHP 8.2+, Composer, Node 20, and PostgreSQL (or SQLite for a quick start).

```bash
git clone https://github.com/KylePep/calorie-counter.git
cd calorie-counter

composer install
npm install

cp .env.example .env
php artisan key:generate
```

Edit `.env` to set the database and these app-specific keys:

| Variable | Purpose |
| --- | --- |
| `DB_CONNECTION`, `DB_URL`, `DB_SSLMODE` | Database connection (use `DB_SSLMODE=require` for Neon) |
| `FOOD_DATA_API_KEY` | USDA FoodData Central API key ([free signup](https://fdc.nal.usda.gov/api-key-signup)) |
| `GOOGLE_CLOUD_PROJECT_ID`, `GOOGLE_CLOUD_STORAGE_BUCKET` | Bucket for food photos |
| `GOOGLE_CLOUD_KEY_FILE` | Path to the service-account JSON key |

Then run:

```bash
php artisan migrate
php artisan serve     # in one terminal
npm run dev           # in another
```

### Tests

```bash
./vendor/bin/pest
```

## Deployment

Production runs as a Docker container on Render's free tier, with a Neon serverless Postgres database, behind a Cloudflare-managed subdomain. The [Dockerfile](Dockerfile) runs on its own: push to `main` and Render builds the image and deploys it, and migrations run automatically when the container starts.

## Author

**Kyle Peppersack** · [GitHub @KylePep](https://github.com/KylePep)
