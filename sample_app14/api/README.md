# Studio Hours — sample app 14

Rooms and equipment booking for one creative venue, with a paired MkFrame frontend at
`http://127.0.0.1:5180/sample_app14/ui/` and JSON API on port **9414**.
The design uses cobalt, acid yellow, oversized sans-serif typography and an architectural grid.

```sh
bundle install
bundle exec rake db:seed  # explicit migration + illustrative data, preserves existing records
bundle exec rake spec    # private in-memory request tests
PORT=9414 bundle exec rake dev
```

Depends on the latest published `mk_framework` 0.2.5 (verified 2026-09-12), Sequel,
SQLite and TZInfo. Boot never creates tables or seeds data. Override `DATABASE_URL`
for an alternate SQLite database. UTC is used for storage; all venue inputs and displays
use **Europe/Zurich**, including daylight-saving transitions. Responses use ISO 8601 dates.

| Local demo account | Password | Access |
| --- | --- | --- |
| member@studio.test | member144556 | Own reservations |
| admin@studio.test | admin144556 | Resources, hours, all reservations, maintenance |

Registration creates ordinary members only. Passwords use salted PBKDF2-SHA256;
8-hour cookie sessions are hashed in SQLite, HttpOnly, SameSite Strict and revoked on sign-out.

## API

Writes take JSON. `POST` creates return 201. Updates accept PATCH, PUT and legacy POST;
DELETE also retains `POST /resource/:id/delete` compatibility. Errors are structured JSON.
List paging uses `limit` (default 25, maximum 100) and `offset` (bounded by the framework).

| Endpoint | Contract |
| --- | --- |
| `GET /catalog` | Timezone, venue's current date, resource kinds; admins also get all resources including hidden ones |
| `GET /resources` | `{resources,total,timezone}`; database-wide `q` and `kind` filters, bounded paging |
| `GET /resources/:id` | `{resource,timezone}` including weekday opening intervals |
| `GET /availability?resource_id=1&date=YYYY-MM-DD` | Opening interval, quarter-hour slots and anonymous occupied/maintenance intervals |
| `POST /resources/:resource_id/bookings` | Create a booking scoped to the URL resource; ignores conflicting body resource IDs |
| `POST /bookings` | Equivalent creation using `resource_id` in the body |
| `GET /bookings` | `{bookings,total}`; member's own bookings, or all bookings for admins; filters `date` and `status` |
| `DELETE /bookings/:id` | Cancel an upcoming confirmed booking; owner or admin only |
| `POST /manage_resources` | Admin creates a resource and its opening rules transactionally |
| `PATCH /manage_resources/:id` | Admin edits details/rules/visibility; requires current `version` |
| `GET /blocks`, `POST /blocks`, `DELETE /blocks/:id` | Admin maintenance management |
| `GET /sessions`, `POST /sessions`, `DELETE /sessions/current` | Session status, login and logout |
| `POST /accounts` | Register with `name`, `email`, `password` |
| `POST /uploads`, `GET /uploads/:id` | Authenticated PNG/JPEG/WebP uploads up to 5 MB; locally stored SQLite bytes |

Booking input: `resource_id`, `date`, `start_time`, `end_time`, `purpose`.
Maintenance input uses `reason` instead of `purpose`. Times use `HH:MM` on quarter-hour
boundaries. The end must follow the start on the same venue day, with a maximum 12-hour
wall-clock interval, in the future within the next 365 days. Nonexistent and ambiguous
local DST times are rejected explicitly.

Resource fields: `name`, `description`, `kind` (`meeting`, `podcast`, `photo`, `equipment`),
`capacity`, `amenities`, `image_url`, `active`, `opening_hours`.
Rules are arrays of `{weekday, opens, closes}`: Sunday is 0, times are minutes since midnight,
one interval per weekday. Omitted days are closed. An empty array closes all days.
Updates require `version` and reject stale writes. Changes to opening rules that would invalidate
future reservations return 409; cancel affected bookings first. Hiding a resource stops new
bookings and preserves the booking history. Resources with history are not hard-deleted.

Booking and block conflict checks run inside SQLite `BEGIN IMMEDIATE` transactions. Intervals
are half-open: 10:00–11:00 and 11:00–12:00 can coexist. Any intersection with another confirmed
booking or maintenance block returns 409. Cancellation releases the interval while keeping history.
Public calendar events disclose only busy times and generic labels, never member names or purposes.
Maintenance is visible even on a closed day. Uploaded images are public media; account and booking data
remain protected.

No external calendars, payments, reminders, messages or recurring bookings. Demo resource
specifications and photographs are illustrative. New artwork uses the exact GPT Image 2.5 Sunburst
endpoint at high/xhigh; original prompts and request metadata remain beside local assets.

## Browser checks

```sh
npm run build
```

Aligned with the published CLI workflow on
2026-09-12 using `mk_framework` **0.2.5**. This backend is self-contained: local
upload validation, fixtures and `db/seeds.rb` require no repository support files.
The app-level default `bundle exec rake` starts Puma on **3000**; `HOST` and `PORT`
override it. Run `bundle exec rake spec` for isolated checks. Tests ignore
`DATABASE_URL`; development keeps `sample_app14.db`. Migrations and seeds run only
through explicit tasks.

From the parent repository, `bundle exec rake` checks all backends and
`bundle exec rake 'start_app[14]'` starts this pair at
`http://127.0.0.1:5194/` with API port **9414**. Startup does not migrate or seed.

Seeding preserves the existing per-record guards and transaction, adding missing
illustrative fixtures without rewriting existing records.
