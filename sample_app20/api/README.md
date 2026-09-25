# Fieldwork — App 20

A private plant collection and care journal with botanical specimen portraits, an arched greenhouse hero, parchment surfaces and moss-green type. Each plant has a care rhythm, a history of watering/feeding/repotting/pruning, and dated growth milestones with optional photographs and height measurements.

The original ideas document ended at App 19. Fieldwork extends that collection as App 20, following the proposed plant-journal direction stated during implementation.

Open http://127.0.0.1:5180/sample_app20/ui/. API: http://127.0.0.1:9420.

Account: `keeper@fieldwork.test` / `garden208112`.

```sh
bundle install
bundle exec rake db:seed # explicit migrations and illustrative greenhouse
bundle exec rake spec   # isolated request specs
PORT=9420 bundle exec rake dev
```

Uses published `mk_framework` 0.2.5, SQLite, local PBKDF2 accounts, hashed eight-hour sessions and private image uploads. Boot never seeds or migrates. Tests use isolated in-memory databases.

## Behavior and API

Care dates use calendar days. Water and feed due dates equal the latest corresponding care date plus the configured interval, falling back to acquisition date when there is no history. Backdated logs cannot displace newer care; deleting a record recalculates the next due date. One care action per kind/day/plant is enforced by a unique constraint. Intervals are 1–365 days; care and growth dates must be between acquisition and today. Schedules are reminders to check the plant, not automated watering instructions.

Plants, care records, growth entries and uploaded photos are scoped to the owning account, including against other administrators. Archiving preserves the complete notebook, removes the plant from active reminders and prevents new care/growth entries until restored. Deletion removes its care and growth records. Plant and growth edits carry optimistic versions.

JSON writes; creates return 201, session creation and other actions return 200. PATCH/PUT updates and retained POST member update/delete routes are supported.

| Resource | Behavior |
| --- | --- |
| `/sessions`, `/accounts` | Local sign in, member signup and logout |
| `GET /catalog` | Light levels, care kinds and local portrait choices |
| `GET /plants` | `{plants, total, locations, stats}`; literal name/species `q`, exact `location`, `status=due/archived`, bounded pagination |
| `GET /plants/:id` | `{plant, care_logs, growth_entries}`, including server-derived due dates |
| `POST /plants`, `PATCH/PUT/DELETE /plants/:id` | Plant metadata, photo, care intervals, archive/restore and version |
| `POST /care_logs` | `{plant_id, kind, date, notes}`; water/feed/repot/prune |
| `DELETE /care_logs/:id` | Undo care and recalculate due dates |
| `POST /growth_entries`, `PATCH/PUT/DELETE /growth_entries/:id` | `{plant_id, title, date, notes, image_url, height_cm, version}` |
| `POST /uploads`, `GET /uploads/:id` | Owner-only PNG/JPEG/WebP data-URL uploads up to 5 MB |

New accounts have empty greenhouses. The explicit seed creates three plants for the keeper account and preserves existing data. Everything runs locally; no plant-identification service, outbound reminders or external accounts.

## UI checks and artwork

Seven local Sunburst images: `hero`, `monstera`, `fern`, `rubber`, `brand`, `sprites`, and `footer`, under `sample_app20/ui/assets/`. Hero uses xhigh and all others high. Exact endpoint: `openai/gpt-image-2.5/sunburst/text-to-image`; the existing Ruby/fal tool preserves all prompts, dimensions, request IDs and settings in adjacent JSON and the manifest. Browser artifacts are under the UI checkout's `artifacts/sample20-*`.

## CLI alignment

Aligned with the published `mk_framework` 0.2.5 CLI. App-level `bundle exec rake`
starts Puma on port 3000; `HOST` and `PORT` override it. Use `rake spec` for
isolated checks. Root `bundle exec rake` checks all samples, and root
`bundle exec rake 'start_app[20]'` starts the paired frontend and API.

This backend is self-contained: migrations and `db/seeds.rb` run only through
explicit tasks, and local `UploadStore` owns image validation and storage.
Development data remains in `sample_app20.db`; `DATABASE_URL`, `DB_POOL_SIZE`
and `DB_POOL_TIMEOUT` configure deployment connections. Request specs load the
actual `config.ru` with a private in-memory database that ignores `DATABASE_URL`.
Existing domain transactions, seed guards, response envelopes and legacy POST
routes are preserved.
