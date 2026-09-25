# VOLTÉ — electric inventory and reservations

Aligned with the published MK Framework 0.2.5 `mk_frame_init` structure, with reservation persistence and a private backoffice. The inventory contains fictional pre-owned electric luxury sport sedans and NSX-inspired electric coupes. All seed specifications, prices, mileage and condition are illustrative; this is not Acura inventory or an assertion that the NSX is fully electric.

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed   # optional; preserves an existing inventory
bundle exec rake spec
PORT=9409 bundle exec rake dev
```

Frontend: `../ui/` from this directory. From the repository root,
`bundle exec rake 'start_app[9]'` starts this pair; `bundle exec rake dev` starts
the collection. Open `http://127.0.0.1:5180/sample_app09/ui/`.

The app depends on the published `mk_framework` gem (`~> 0.2.5`) and is self-contained:
its database connection, migration/seed tasks and fixtures live in this directory.

After explicit migration, `bundle exec rake` (or `bundle exec rake dev`) starts Puma
on port 3000; `HOST` and `PORT` override the bind. App-level `rake spec` runs tests;
root `bundle exec rake` checks all backends. Boot and development tasks never
migrate or seed. `db:seed` loads local fixtures transactionally only when the main
table is empty. Datetimes use UTC; `DATABASE_URL`, `DB_POOL_SIZE` and
`DB_POOL_TIMEOUT` configure deployment connections. Tests ignore `DATABASE_URL`.

Legacy POST update/delete routes remain disabled. Use PATCH/PUT and DELETE for
member mutations. Controllers prepare records for one framework lifecycle write;
handlers receive raw data and format responses without database access.

| Method | Path | Behavior |
| --- | --- | --- |
| GET | `/vehicles?limit=24&offset=0` | `{vehicles: [...]}`; optional `body_style` and `availability` filters |
| POST | `/vehicles` | Create inventory; 201 `{vehicle: {...}}` |
| GET / PATCH / PUT / DELETE | `/vehicles/:id` | Inventory CRUD; reserved vehicles cannot be deleted |
| POST | `/reservations` | Reserve a vehicle; 201 `{reservation: {reference, vehicle_id, created_at}, message}` |

Vehicle attributes: `name`, `description`, `body_style` (`sedan`/`coupe`), `year`, `mileage_km`, `price_cents`, `battery_kwh`, `range_km`, `dc_charge_kw`, `ac_charge_kw`, `charge_minutes` (10–80%), `battery_health` (percent), `condition`, and `image_url` (local artwork key). `availability` is managed by the reservation transaction, not client mass assignment.

```json
{"vehicle_id": 1, "name": "Alex Taylor", "email": "alex@example.test", "phone": "+41 79 123 45 67"}
```

Reservations require a nonblank name, a plausible email address, and a phone number containing 7–15 digits. A single immediate SQLite transaction inserts the reservation and marks the vehicle reserved. A unique vehicle foreign key provides a second constraint against double booking. An invalid reservation rolls back completely; a repeated booking returns 409. The confirmation reference survives in the database. Reservations have no automatic expiry or cancellation flow in this sample.

There is no public reservation list or contact-data endpoint. Public responses omit name, email and phone; request-error logging filters those fields. No payment is taken, and no email or SMS is sent. The local sample's inventory CRUD is unauthenticated; the website exposes browsing and reservations.

Normal runs use `sample_app9.db`, or `DATABASE_URL`. Migrations never run at boot. Tests migrate private in-memory SQLite databases, ignoring development database settings. The reservation suite covers persistence, response privacy, invalid contacts, rollback, double booking, reserved deletion protection and protected availability.

The password-protected backoffice is at `http://127.0.0.1:5180/sample_app09/ui/#/admin`, or use **Backoffice** in the showroom navigation. Demo password: **admin482619** (no username). Override it on the backend with `VOLTE_ADMIN_PASSWORD`. Apply `bundle exec rake db:migrate` and restart an existing API process after updating.

The read-only dashboard shows every reservation, customer name/email/phone, vehicle, price, reference and creation date. Search covers all records, with newest-first pages of 20 and reservation/available-vehicle counts. It includes reload persistence, refresh, empty and error states, responsive mobile cards and explicit sign-out.

| Method | Path | Behavior |
| --- | --- | --- |
| POST | `/admin_sessions` | JSON `{password}`; establishes an 8-hour HttpOnly, SameSite=Strict cookie (Secure over HTTPS) |
| DELETE | `/admin_sessions/current` | JSON `{}`; revokes the session and clears its cookie |
| GET | `/admin_reservations?limit=20&offset=0&q=...` | Authenticated customer/vehicle list, filtered `total`, global `total_reservations`, `available_vehicles`, `limit`, `offset` |

Session tokens are random and stored only as SHA-256 digests. Admin responses use `Cache-Control: no-store`; password fields are filtered by the framework logger. Login is limited to 10 attempts per minute per IP per application process. Password/session mutations require JSON. The sample inventory APIs remain local demo APIs. The backoffice does not add editing, cancellation, payments or messages.

Reservation creation keeps its explicit immediate transaction and returns only
public confirmation attributes after saving the reservation and vehicle once.
`AdminAuth` remains the local session/authentication helper; session responses
retain their existing HTTP 200 status. All request specs load the actual `config.ru`
and use app-local fixtures, including private backoffice coverage.
