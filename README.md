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

Each role sees its own navigation and its own slice of the data: the customer sees their
company's requests, the technician sees the jobs assigned to them. A "Switch role" control in
the sidebar makes it easy to demo all three.

## Responsive layout

| Width | Layout |
| --- | --- |
| 960px and up | Sidebar navigation, top bar with search and "New request", split sign-in page |
| Below 960px | App bar, bottom navigation bar, floating "New request" button, single-column sign-in |
| List under 720px | Requests show as cards instead of a table |
| Detail under 860px | The two detail columns stack |

Breakpoints live in `lib/widgets/common.dart` (`Breakpoints`).

## Project structure

```
lib/
  main.dart                    App entry: shows sign-in or the console
  app/app_state.dart           In-memory state (session, role, requests) standing in for a backend
  models/                      ServiceRequest, statuses, priorities, roles and navigation
  theme/app_theme.dart         Design tokens and the Material theme
  widgets/common.dart          Shared pieces: pills, cards, fields, breakpoints
  screens/auth/                Sign in, register, reset password
  screens/console/             Shell (sidebar / bottom bar), queue, request detail
  screens/create_request_screen.dart, attach_photos_screen.dart
assets/fonts/                  Plus Jakarta Sans and IBM Plex Mono (SIL OFL), bundled
```

## Running it

Requires Flutter 3.27 or newer.

```
flutter pub get
flutter run -d chrome      # web
flutter run                # a connected Android or iOS device / simulator
flutter test               # widget tests at desktop and phone sizes
flutter build web          # production web build in build/web
```

## Design

Colors, type and radii in `lib/theme/app_theme.dart` follow the "FieldOps Web App" design
(deep teal on a cool neutral scale). There is no automated sync with the design file: when a
token changes there, update the matching constant here by hand.
