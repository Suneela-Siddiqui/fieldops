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
| Customer | `create_request`, `add_note`, `add_attachment`, `pay_invoice` |
| Dispatcher | `create_request`, `assign_technician`, `set_priority`, `schedule_visit`, `add_note`, `add_attachment`, `set_user_role` |
| Technician | `start_job`, `save_diagnosis`, `set_check`, `add_part`, `set_part_quantity`, `add_note`, `add_attachment`, `hold_for_parts`, `resolve_job`, `close_visit` |

Rules the server enforces: a fix needs the required checklist items; closing on the phone needs the
customer's name; resolved requests are read-only; resolving raises the invoice with 20% VAT.
`pay_invoice` only marks an invoice paid. There is no payment provider yet.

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
npx supabase db push
```

3. Sign up in the app, then make yourself the first dispatcher in the SQL editor:

```sql
update public.profiles set role = 'dispatcher'
where id = (select id from auth.users where email = 'you@example.com');
```

After that, dispatchers set other people's roles with `set_user_role`. New sign-ups are always customers.

The app will use the project URL and the publishable key. Those two are safe to ship. The secret key
and the database password never go in the app or the repo.
