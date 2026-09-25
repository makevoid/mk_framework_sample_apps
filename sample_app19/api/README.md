# Night Archive — App 19

An astronomy discovery gallery, private collections with annotations, and a personal observing journal. The UI combines midnight blue, celestial serif typography, an imagined observatory landscape, and real attributed NASA Astronomy Picture of the Day media.

Open http://127.0.0.1:5180/sample_app19/ui/. API: http://127.0.0.1:9419.

Account: `observer@nightarchive.test` / `observe197001`. New accounts start with empty private journals and collections.

```sh
bundle install
bundle exec rake db:seed # explicit migrations, accounts, three cached NASA entries
bundle exec rake spec   # isolated request specs
PORT=9419 bundle exec rake dev
```

Uses published `mk_framework` 0.2.5, SQLite, PBKDF2 passwords and hashed eight-hour sessions. Boot never migrates or seeds. Request specs use isolated in-memory databases and stub external requests.

## NASA integration

The backend alone contacts `https://api.nasa.gov/planetary/apod`. Set `NASA_API_KEY` in the backend environment for a personal developer key; otherwise the shared `DEMO_KEY` is used. Keys never enter the browser, source, or transport-error logs. [NASA authentication](https://api.nasa.gov/assets/html/authentication.html) documents the lower demo-key quota; [NASA's APOD API documentation](https://github.com/nasa/apod-api) describes dates, ranges, media types and attribution. These sources and a live three-day response were checked on 2026-09-12.

`GET /discovery?date=YYYY-MM-DD` or `?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` returns `{entries, source, warning}`. Requests are bounded to seven days between 1995-06-16 and today; conflicting date/range parameters are rejected. A complete cached range avoids an external request. Otherwise the provider response is normalized and cached transactionally by date. The app limits external calls to one per ten seconds per process, uses connection/read timeouts, validates media URLs and types, and sanitizes failures. Outages or quota exhaustion return cached entries and a useful warning. Saved collections, notes and observing logs remain usable.

The explicit seed preserves three real APOD metadata responses from 2024-01-01 through 2024-01-03 in `db/apod-seed.json`. Media URLs stay with their original providers; the cache stores metadata, not downloaded NASA image bytes. Viewing remote photographs still requires the media host. Videos open as links to their original provider, with no arbitrary embedded HTML. Every entry retains copyright information, a source-page link and its explanation. Generated decorative art is labeled separately and never presented as NASA media.

## Local API

JSON writes; creates return 201, sign-in and other actions return 200. PATCH/PUT and retained POST member updates/deletion are supported. Versioned edits require integer `version`; stale edits return 409.

| Resource | Behavior |
| --- | --- |
| `/sessions`, `/accounts` | Local sign in, signup and logout |
| `GET /catalog` | Provider and request-range information, no key value |
| `GET /entries` | `{entries, total}`; cached title search and bounded pagination |
| `GET /entries/:id` | `{entry}`; public cached NASA metadata |
| `GET/POST /collections`, `GET/PATCH/PUT/DELETE /collections/:id` | Private `{name, description}` collections with versions |
| `POST /saved_entries` | `{collection_id, entry_id, notes}`; duplicate collection/entry saves return 409 |
| `PATCH/PUT/DELETE /saved_entries/:id` | Private notes editing and removal |
| `GET/POST /observations`, `PATCH/PUT/DELETE /observations/:id` | Private title, date, equipment, conditions, notes, image URL and version |
| `POST /uploads`, `GET /uploads/:id` | Private PNG/JPEG/WebP files up to 5 MB, submitted as a data URL |

Collections, notes, observing logs and uploads remain private even from other administrator-role accounts. Deleting a collection removes only its saved links and notes; shared NASA entries remain. Observation dates cannot be in the future.

## UI checks and artwork

The isolated browser workflow covers cached discovery, attribution, gallery/detail layouts, accounts, collection/save/note CRUD, reload persistence, observing-log CRUD, real uploads and privacy. Provider normalization, videos, invalid dates, cache hits and outage fallback are covered in backend specs.

Decorative files: `sample_app19/ui/assets/{hero,brand,sprites,footer}.webp`. Hero uses xhigh; the rest high. All use `openai/gpt-image-2.5/sunburst/text-to-image` through the Ruby/fal tool. Prompts, request IDs, sizes and settings live in adjacent JSON and the prompt manifest. Screenshots are in `artifacts/sample19-*` in the UI checkout.

## CLI alignment

Aligned with the published `mk_framework` 0.2.5 CLI. App-level `bundle exec rake`
starts Puma on port 3000; `HOST` and `PORT` override it. Use `rake spec` for
isolated checks. Root `bundle exec rake` checks all samples, and root
`bundle exec rake 'start_app[19]'` starts the paired frontend and API.

This backend is self-contained: migrations and `db/seeds.rb` run only through
explicit tasks, and local `UploadStore` owns image validation and storage.
Development data remains in `sample_app19.db`; `DATABASE_URL`, `DB_POOL_SIZE`
and `DB_POOL_TIMEOUT` configure deployment connections. Request specs load the
actual `config.ru` with a private in-memory database that ignores `DATABASE_URL`.
Existing domain transactions, seed guards, response envelopes and legacy POST
routes are preserved.
