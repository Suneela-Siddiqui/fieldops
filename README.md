# FieldOps

A field service management app connecting customers, dispatchers, and technicians —
built from the `PRACFIELDOPS` Jira sprint and matched to the FieldOps Design System
(v5, "Marketplace Teal").

## Screens

**Sprint 1 — Authentication**
- Splash
- Login (PRACFIELD-13)
- Register (PRACFIELD-14)
- Reset password (PRACFIELD-15)
- Role access (PRACFIELD-16)
- Today's jobs (home)

**Sprint 2 — Customer requests**
- Create service request (PRACFIELD-9)
- Attach photos to a request (PRACFIELD-12)
- My requests list (PRACFIELD-10)
- Request details (PRACFIELD-11)

## Running it

```
flutter pub get
flutter run
```

## Design system

Colors, spacing and radii live in `lib/theme/app_theme.dart`, mirroring the
FieldOps Design System artifact's `tokens.json` 1:1. There is no automated
sync between the two — when the design system's tokens change, update the
matching constants here by hand.
