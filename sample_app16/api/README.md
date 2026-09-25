# Assembly — App 16

A local community event directory with independent workshop capacities, registrations,
FIFO waitlists, speaker profiles, downloadable calendars and an organizer desk.
The paired MkFrame/Pug UI is `/sample_app16/ui/` at port 5180; API port 9416.
Uses published `mk_framework ~> 0.2.5` (verified latest on 2026-09-12).

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed  # explicit illustrative data; preserves existing events
bundle exec rake spec
bundle exec rake routes
PORT=9416 bundle exec rake dev
```

Demo accounts, created only by `db:seed`:

| Role | Email | Password |
| --- | --- | --- |
| Organizer | organizer@assembly.test | organizer164778 |
| Member | member@assembly.test | member164778 |
| Admin | admin@assembly.test | admin164778 |

Signup creates members only. Organizers manage their own events; administrators can
manage all events. Attendee names and emails are available only to the appropriate
organizer/admin. Personal registrations are always scoped to the signed-in user.
Passwords use salted PBKDF2; sessions use random tokens stored as hashes, expire after
eight hours, and use HttpOnly/SameSite=Strict cookies. JSON is required for writes.

## API

| Method | Path | Response / behavior |
| --- | --- | --- |
| GET / POST | `/sessions` | Current user / sign in (`email`, `password`) |
| DELETE | `/sessions/current` | Revoke the current session |
| POST | `/accounts` | Create member (`name`, `email`, `password`) |
| GET | `/catalog` | Supported topic tags |
| GET | `/events` | Published upcoming events; `q`, `tag`, UTC `date`, `limit`, `offset`; `{events,total}` |
| GET | `/events/:id` | Published event with organizer, speakers and sessions; `{event}` |
| GET / POST | `/manage_events` | Private paginated event list / create draft |
| GET / PATCH / PUT | `/manage_events/:id` | Private detail / versioned event update |
| POST | `/workshops` | Create session with `event_id` |
| PATCH / PUT / DELETE | `/workshops/:id` | Versioned session edit / remove unused draft session |
| POST | `/workshops/:workshop_id/registrations` | Register using the URL-scoped session |
| POST | `/registrations` | Compatibility creation using `workshop_id` |
| GET | `/registrations` | Own registrations, status and current waitlist positions |
| DELETE | `/registrations/:id` | Cancel own upcoming, not checked-in place; promote next guest |
| GET | `/attendees?event_id=N` | Private attendees and confirmed/waitlisted/checked-in totals |
| PATCH / PUT | `/checkins/:id` | Set `checked_in` boolean on a registration |
| GET | `/calendar/:workshop_id.ics` | Download a public session as an RFC-style UTC calendar file |
| POST | `/uploads` | PNG/JPEG/WebP data URL in `data`, up to 5 MB; `{image_url}` |
| GET | `/uploads/:id` | Local event artwork |

Creates return 201, login and other successful actions 200. Resource updates retain
POST member compatibility and deletes retain POST `/:id/delete`. Handlers format raw
controller results; multi-record controller operations persist explicitly once.

Event fields: `title`, `description`, `venue`, local `image_url`, `tags`, `status`,
`speakers: [{id?,name,bio}]`, and `version` on edits. States are draft, published and
cancelled. Save the draft, create at least one future session, then publish. Cancelled
events cannot reopen. Cancellation cancels every active registration and clears check-ins.
Speaker edits are transactional; a referenced speaker cannot be removed accidentally.

Session fields: `event_id`, `title`, `agenda`, `starts_at`, `ends_at`, `capacity`,
optional event-scoped `speaker_id`, and edit `version`. Times require ISO 8601 with an
explicit offset and are stored/displayed as UTC. Sessions last at most 24 hours.
Capacity is 1–1000; it cannot drop below confirmed attendance. Active registrations
prevent time changes; registration history prevents deletion. Stale edits return 409.

Registration and promotion use SQLite `BEGIN IMMEDIATE` transactions. A unique
session/user constraint rejects duplicates. Rejoining after cancellation goes to the
back of the queue. Capacity increases also promote waiting guests. Promotion stops
when the session starts. Waitlist order is creation time then registration ID.
Check-in is limited to confirmed guests from 24 hours before start through session end.
Calendar text escapes separators/newlines and folds UTF-8 lines at 75 bytes.

Free events only. No tickets, payments, outbound email, calendar service or external
account provider. Waitlist updates are visible on reload in My places.

## Verification

Backend request specs use isolated in-memory databases. Root `bundle exec rake` also
migrates twice and boots every sample in a temporary production database.
From the sample collection root:

```sh
npm run build
```

Aligned with the published CLI workflow on
2026-09-12 using `mk_framework` **0.2.5**. Upload validation, fixtures and
`db/seeds.rb` are local to this backend. The app-level default `bundle exec rake`
starts Puma on **3000**; `HOST` and `PORT` override it. Use `bundle exec rake spec`
for tests, which ignore `DATABASE_URL` and use a private in-memory database.
Development keeps `sample_app16.db`; migrations and seeds run only through explicit
tasks, preserving the existing seed guards and transactions.

From the parent repository, `bundle exec rake` checks every backend, and
`bundle exec rake 'start_app[16]'` starts this pair at
`http://127.0.0.1:5196/` with API port **9416**. Startup does not migrate or seed.
