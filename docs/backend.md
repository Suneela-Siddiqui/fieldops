# Backend

FieldOps runs on [Supabase](https://supabase.com): a Postgres database with logins, photo
storage and live updates. Everything is defined in `supabase/`, so a new project can be built
from this repo.

```
supabase/
  config.jsonc        Settings for the local copy
  migrations/         Tables, access rules, workflow functions, photos and live updates
  seed.sql            Demo data: the app's eight sample requests
  tests/              Database tests, run on every pull request that touches supabase/
```

## How it works

- **Reading:** the apps read tables directly. Row-level security filters every query, so a
  dispatcher gets everything, a customer gets their own company, and a technician gets their own jobs.
- **Changing:** the apps can't write to tables, apart from their own name and phone. Each action is
  a function that checks the role, makes the change and adds the timeline entry in one step.

| Who | Functions |
| --- | --- |
| Customer | `create_request`, `add_note`, `add_attachment`, `report_payment`, `cancel_request`, `reopen_request` |
| Dispatcher | `create_request`, `assign_technician`, `set_priority`, `schedule_visit`, `cancel_request`, `reopen_request`, `add_note`, `add_attachment`, `set_payment_details`, `confirm_payment`, `reject_payment`, `save_technician`, `add_customer`, `rename_customer`, `save_contact`, `set_user_role` |
| Technician | `start_job`, `save_diagnosis`, `set_check`, `add_part`, `set_part_quantity`, `add_note`, `add_attachment`, `close_visit` |
| Everyone | `update_my_profile`, `mark_notifications_read` |

Rules the server enforces: a fix needs the required checklist items; closing on the phone needs the
customer's name; resolved and
cancelled requests are read-only; resolving raises the invoice with 20% VAT. Customers can cancel until
work starts and reopen a repair for 30 days. A return visit isn't billed again.

**Payments** are by bank transfer. The customer sends the money, then reports it with `report_payment`.
Dispatch checks the bank and either confirms it or sends it back with a reason. Only dispatch can mark
an invoice paid. There is no card payment provider yet.

**Photos** go in the private `request-photos` bucket as `<request id>/<file>`. Upload first, then
call `add_attachment`.

## Run it on your computer

Needs Docker Desktop and Node.

```
npx supabase start       # first run downloads the images
npx supabase db reset    # rebuild the database with the demo data
npx supabase test db     # run the tests
```

Demo logins, all with the password `fieldops-demo`:

| Role | Email |
| --- | --- |
| Dispatcher | dispatch@fieldops.example |
| Customer (Meridian Ltd) | priya@fieldops.example |
| Customer (Bramble Foods) | tom@fieldops.example |
| Technician (ENG-2214) | eng-2214@fieldops.example |
| Technician (ENG-2216) | eng-2216@fieldops.example |

These passwords are public. Don't load `seed.sql` into a hosted project that holds real data.

## Set up the hosted project

1. Create a project at https://supabase.com/dashboard and keep the database password somewhere safe.
2. In this folder:

```
npx supabase login
npx supabase link --project-ref <the id in your project's URL>
npx supabase db push --remote
```

3. Sign up in the app, then make yourself the first dispatcher in the SQL editor:

```sql
update public.profiles set role = 'dispatcher'
where id = (select id from auth.users where email = 'you@example.com');
```

Refresh the app after that. New sign-ups are always customers.

4. In the dashboard, under Authentication > URL Configuration, set the site URL to where the web app
   is hosted. Add that address and `com.fieldops.app://auth` to the redirect URLs, so the links in
   confirmation and reset emails open the app.

## Connect the apps

Copy `backend.example.json` to `backend.json` (git ignores it) and fill in the project URL and the
publishable key from the dashboard. For the local copy, `npx supabase status` prints both. Then:

```
flutter run -d chrome --dart-define-from-file=backend.json
flutter build web --dart-define-from-file=backend.json
flutter build appbundle --dart-define-from-file=backend.json
```

Without those two values the apps run on built-in demo data and need no backend.

The URL and the publishable key are safe to ship. The secret key and the database password never go
in the app or the repo.

An Android emulator reaches the local copy at `http://10.0.2.2:54321`, not `127.0.0.1`.

## Add engineers and customers

Dispatch does this in the web app, under Technicians and Customers. No SQL is needed.

1. Press **Add engineer** or **Add customer** and enter the email the person will sign in with.
2. Ask them to create an account in the app with that email.
3. Once they confirm the email, they are signed in as that engineer, or join that company.

Someone who already has an unused account is linked as soon as dispatch adds them.

Keep "Confirm email" turned on in the dashboard, under Authentication > Sign In / Providers > Email.
Without it, anyone who knows an engineer's email could sign up as them.

Engineers can also sign in on the phone with an ID, which stands for the email `eng-0000@<your domain>`.
To use that, add the engineer with that email, create the same user in the dashboard with auto-confirm,
and set `"ENGINEER_EMAIL_DOMAIN": "yourcompany.com"` in `backend.json`.

## Test the apps against the local copy

```
npx supabase db reset
flutter test test/backend --dart-define-from-file=backend.json
```

These sign in as each role and take a request from report to paid invoice. They create data, so
don't point them at a hosted project. A plain `flutter test` skips them.
