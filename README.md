# FieldOps

A field service management app that connects customers, dispatchers and technicians.
One Flutter codebase runs as a **web app**, an **Android app** and an **iOS app**. Every
screen chooses its layout from the available width, so the same code gives a desktop
console in the browser and a thumb-friendly layout on a phone.

| Web: request queue | Web: request detail |
| --- | --- |
| ![Request queue on the web](docs/screenshots/web-request-queue.png) | ![Request detail on the web](docs/screenshots/web-request-detail.png) |

| Web: sign in | Phone: queue | Phone: detail |
| --- | --- | --- |
| ![Sign in](docs/screenshots/web-sign-in.png) | ![Queue on a phone](docs/screenshots/phone-request-queue.png) | ![Detail on a phone](docs/screenshots/phone-request-detail.png) |

## What's in it

**Sprint 1: Authentication**
- Sign in with a role picker (Dispatcher, Customer, Technician), register, reset password

**Sprint 2: Service requests**
- Request queue with live stats, filters (All, Unassigned, SLA risk, Open) and search
- Request detail: facts, description, photos, activity timeline, equipment, customer contact
- Dispatchers assign or reassign a technician; technicians mark arrival, parts hold and resolution;
  anyone can add a note. Every change lands on the activity timeline.
- Create a request and attach photos (the new request appears at the top of the queue)

**Sprint 3: Dispatching (web)**
- Change a request's priority and sort the queue by priority (PRACFIELD-21)
- SLA deadlines with a live countdown, amber when close and red when overdue (PRACFIELD-22)
- Schedule a technician visit and see it on the Schedule page (PRACFIELD-19)
- Inline validation and a password strength meter on the auth forms (PRACFIELD-29)
- A URL for every page, so links can be bookmarked and shared and Back works (PRACFIELD-30)

**Sprint 4: Technician workflow (web)**
- Start a job; the start time is recorded and dispatch sees it In progress (PRACFIELD-25)
- Job sheet: record and edit the diagnosis (PRACFIELD-26)
- Per-category service checklist; required items gate Mark resolved (PRACFIELD-27)
- Record parts used with quantities (PRACFIELD-28)

**Sprint 5: Remaining web pages**
- Technicians: skills, availability and workload for every engineer (PRACFIELD-31)
- Customers: accounts, sites and their open requests (PRACFIELD-32)
- Reports: open and resolved counts, SLA compliance, workload by priority, category and technician (PRACFIELD-33)
- My equipment: the customer's equipment register with Report a fault (PRACFIELD-34)
- Invoices: one invoice per resolved request with VAT, balance due and Pay (PRACFIELD-35)
- Parts: jobs on parts hold and parts fitted across a technician's jobs (PRACFIELD-36)

**Sprint 6: Mobile app foundations (Android + iOS)**
- App id `com.fieldops.app`, "FieldOps" name and launcher icon on both platforms (PRACFIELD-37)
- Phone app for customers and technicians: large title, account sheet, bottom bar; dispatchers keep the console (PRACFIELD-38)
- Customer sign in with Face ID / fingerprint button, create account, reset password with resend countdown (PRACFIELD-39)
- Technician sign in with engineer ID (PRACFIELD-40)

**Sprint 7: Customer app (Android + iOS)**
- My requests with All / Open / Resolved tabs and a Report a fault button (PRACFIELD-41)
- Report a fault in three steps: equipment, description and urgency, photos (PRACFIELD-42)
- Photo uploads with progress, a failed upload you can retry, up to 6 photos (PRACFIELD-43)
- Request detail: engineer with Call, key facts, progress tracker, notes to the engineer (PRACFIELD-44)

**Sprint 8: Technician app (Android + iOS)**
- Today's jobs in visit order with Next / Parts hold / Done, Navigate and Open job (PRACFIELD-45)
- Job detail: site access notes, reported problem, photos, equipment history, evidence (camera, serial check, parts), job sheet, Start work (PRACFIELD-46)
- Close the job: outcome, what was done, after photos, customer signature (PRACFIELD-47)

**Sprint 9: Device features and release builds**
- Real camera and photo library, Call opens the dialer, Navigate opens maps (PRACFIELD-48)
- Android release signing from a local key, iOS signing steps, store builds (PRACFIELD-49)

**Sprint 10: Website landing page**
- Header, footer and design tokens (PRACFIELD-50), hero with the phone mockup (PRACFIELD-51)
- How it works (PRACFIELD-52), For dispatchers (PRACFIELD-53), For engineers (PRACFIELD-54)
- Outcomes and the closing call to action (PRACFIELD-55)

**Sprint 11: Website pages and launch**
- Mobile menu and section links (PRACFIELD-56), pricing page (PRACFIELD-57)
- Book a demo form with inline validation (PRACFIELD-58)
- SEO and social card, favicon, sitemap, 404 page (PRACFIELD-59), GitHub Pages deploy (PRACFIELD-60)

**Sprint 12: Logo**
- Fast F mark in the website header, footer, favicon and social card (PRACFIELD-61)
- Fast F mark on the web app sign in, sidebar and browser icons (PRACFIELD-62)
- Launcher icons on Android (adaptive) and iOS (PRACFIELD-63)
- Fast F mark on the phone sign in and dispatcher header (PRACFIELD-64)

**Sprint 13: Backend (database)**
- Tables for accounts, equipment, requests and invoices (PRACFIELD-66)
- Access rules for each role (PRACFIELD-67) and the job workflow on the server (PRACFIELD-68)
- Private photo storage and live updates (PRACFIELD-69)
- Demo data, database tests on every pull request, setup guide (PRACFIELD-70)

**Sprint 14: Apps on the backend**
- Real sign in, sign up and password reset (PRACFIELD-71)
- Requests, engineers and invoices load from the database (PRACFIELD-72), and every action is saved to it (PRACFIELD-73)
- Photo uploads and live updates between dispatch, customer and engineer (PRACFIELD-74)

**Sprint 15: Complete flows**
- Pay an invoice by bank transfer: bank details, report the transfer, dispatch confirms, receipt (PRACFIELD-75)
- Cancel a request with a reason, or reopen a repair that didn't hold (PRACFIELD-76)
- Finish a visit on the web with an outcome, a summary and the customer's name; the customer reads what was done (PRACFIELD-77)
- Add and edit engineers and customers in the app; their login is linked by email (PRACFIELD-78)
- My profile: everyone can change their name, phone and password (PRACFIELD-79)
- Notifications with an unread count for every role (PRACFIELD-80)

Each role sees its own navigation and its own slice of the data: the customer sees their
company's requests, the technician sees the jobs assigned to them. On the built-in
demo data, a "Switch role" control in the sidebar makes it easy to show all three.

## Website

The marketing site lives in `website/`: plain HTML, CSS and a little JavaScript, no build step.
Open `website/index.html` in a browser to see it. Pushing to `main` publishes it to
GitHub Pages with `.github/workflows/website.yml`, at
https://suneela-siddiqui.github.io/fieldops/.

| Home | Pricing | Phone |
| --- | --- | --- |
| ![Website home](docs/screenshots/website-home.png) | ![Pricing page](docs/screenshots/website-pricing.png) | ![Website on a phone](docs/screenshots/website-phone.png) |

```
website/
  index.html       Landing page: hero, how it works, dispatchers, engineers, outcomes
  pricing.html     Plans with a monthly / yearly toggle and FAQ
  demo.html        Book a demo / Talk to sales form (validates in the browser; no backend yet)
  404.html         Shown by GitHub Pages for any missing path
  css/styles.css   Design tokens and all page styles
  js/              Mobile menu, pricing toggle, demo form
  img/             Favicon and the social card
```

## Backend

Supabase (Postgres) in `supabase/`: tables, row-level security, workflow functions and tests.
The apps use it when they are given a project URL and publishable key, and fall back to built-in demo
data when they aren't. Setup is in [docs/backend.md](docs/backend.md).

## Responsive layout

| Width | Layout |
| --- | --- |
| 960px and up | Sidebar navigation, top bar with search and "New request", split sign-in page |
| Below 960px | App bar, bottom navigation bar, floating "New request" button, single-column sign-in |
| List under 720px | Requests show as cards instead of a table |
| Detail under 860px | The two detail columns stack |

Breakpoints live in `lib/widgets/common.dart` (`Breakpoints`).

## URLs

The web app uses hash URLs, such as `/#/requests/SR-4821`, so it works on any static host
(GitHub Pages, Netlify, Firebase Hosting) without server rewrite rules. Opening a link while
signed out shows the sign-in page first, then goes to the linked page.

## Project structure

```
lib/
  main.dart                    App entry: shows sign-in or the console
  app/app_state.dart           Session, role and requests; on its own, the built-in demo data
  backend/                     The same state on Supabase: sign-in, loading, actions, photos, live updates
  app/router.dart              URLs for every page (go_router), sign-in redirect for shared links
  models/                      ServiceRequest, statuses, priorities, roles, navigation and billing
  theme/app_theme.dart         Design tokens and the Material theme
  widgets/common.dart          Shared pieces: pills, cards, fields, breakpoints
  screens/auth/                Sign in, register, reset password, new password
  screens/console/             Shell (sidebar / bottom bar), queue, request detail and one view per page
  screens/mobile/              The Android / iOS phone app for customers and technicians
  app/platform.dart            Decides when to show the phone app
  screens/create_request_screen.dart, attach_photos_screen.dart
supabase/                      Database, access rules and tests
assets/fonts/                  Plus Jakarta Sans and IBM Plex Mono (SIL OFL), bundled
```

## Running it

Requires Flutter 3.35 or newer.

```
flutter pub get
flutter run -d chrome      # web, on demo data
flutter run -d chrome --dart-define-from-file=backend.json   # web, on the backend
flutter run                # a connected Android or iOS device / simulator (phone app)
flutter run -d chrome --dart-define=FIELDOPS_MOBILE=true   # the phone app in a browser
flutter test               # widget tests at desktop and phone sizes
flutter build web          # production web build in build/web
flutter build appbundle    # Android release for Google Play
flutter build ipa          # iOS release for the App Store
```

Signing keys, store builds and what the app asks the phone for are in
[docs/mobile-release.md](docs/mobile-release.md).

## Design

Colors, type and radii in `lib/theme/app_theme.dart` follow the "FieldOps Web App" design
(deep teal on a cool neutral scale). There is no automated sync with the design file: when a
token changes there, update the matching constant here by hand.
