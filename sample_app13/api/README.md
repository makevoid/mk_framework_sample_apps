# Pinpoint — Sample 13

A community map directory with approved places and a contributor review workflow. Uses published `mk_framework` 0.2.5, Sequel, SQLite, and the paired MkFrame/Pug UI in `../ui`.

Open http://127.0.0.1:5180/sample_app13/ui/ with the collection running. Backend port: 9413. Seeded venues, opening notes, accessibility claims and coordinates are clearly labeled fictional demo information. Generated architectural photographs are illustrative.

## Run and verify

```sh
bundle install
bundle exec rake db:seed    # explicit migrations + idempotent demo seed
bundle exec rake spec      # isolated request tests
bundle exec rake routes
PORT=9413 bundle exec rake dev
```

The parent repository's `bundle exec rake` checks all backends, and `bundle exec rake dev` starts the collection. `DATABASE_URL` overrides local storage. Server boot never creates tables or seeds records. Tests always use private in-memory databases.

## Demo accounts

| Account | Email | Password |
| --- | --- | --- |
| Contributor | contributor@pinpoint.test | member133445 |
| Administrator | admin@pinpoint.test | admin133445 |

New members can suggest places and edits. Administrators review submissions and hide unsuitable places. Passwords are salted PBKDF2-SHA256 hashes. Random, hashed sessions expire in eight hours and revoke on logout. Cookies are HttpOnly and SameSite Strict, and Secure over HTTPS; writes require JSON. Login and registration are rate limited.

## API contract

Lists return their named arrays with `total`, `limit` and `offset` (default 25, maximum 100). Creates return 201, login and other successful actions return 200. PATCH, PUT and generated legacy POST member update routes are supported.

| Resource | Behavior |
| --- | --- |
| `GET /catalog` | Local categories, amenities, approved-place total |
| `GET /places`, `GET /places/:id` | Only approved, visible canonical places |
| `GET /submissions` | A member's own history; administrators can view all. Filters: `status`, `place_id` |
| `POST /submissions` | Suggest a new place or proposed edit; always pending |
| `PATCH /submissions/:id` | Administrator review: `status` approved/rejected and optional `review_note` |
| `PATCH /manage_places/:id` | Administrator visibility control through JSON `visible: true/false` |
| `POST /uploads`, `GET /uploads/:token` | Local PNG/JPEG/WebP blobs, up to 5 MB each |
| `GET /sessions`, `POST /sessions`, `DELETE /sessions/current`, `POST /accounts` | Local accounts and sessions |

Places have `name`, `description`, `category`, numeric `latitude`/`longitude`, `opening_notes`, `accessibility`, one to six distinct `photos`, and an `amenities` array from the local catalog. Contributors upload their own photos and may retain a place's existing images when suggesting edits. Coordinates are bounded to latitude ±85 and longitude ±180.

Place queries combine `q`, `category`, comma-separated `amenities` (all selected amenities must match), and a geographic bounding box: `west`, `south`, `east`, `north`. Supply all four bounds together. Numbers must be finite and valid; west > east supports crossing the antimeridian while retaining every other filter.

Proposed edits include `place_id` and `base_version`. They never overwrite public data immediately. Approval transactionally writes the canonical place, photos and amenity relationships, increments the version and records the decision. The backend rejects stale approvals, duplicate decisions and edits based on an old version. Rejections retain the existing public place. Private history includes proposed content and review notes, scoped to the contributor or admin.

## Map provider

The demo uses locally bundled **Leaflet 1.9.4** and **OpenStreetMap Standard raster tiles**, choosing a keyless map display instead of the proposed Google Maps/MapTiler accounts. No geocoder, Places API, billing setup, email or external location storage is required. The map is the only external runtime integration; place records and coordinates stay in SQLite.

Provider details were checked against the [Leaflet quick start](https://leafletjs.com/examples/quick-start/) and [OSM tile policy](https://operations.osmfoundation.org/policies/tiles/) on 2026-09-11. The browser uses `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, visible attribution, normal caching and referrer behavior, and no bulk/offline download. OSM availability is best effort; the list, local markers, and coordinate form remain usable when tiles fail. Hosting a higher-traffic service requires choosing suitable map capacity. `VITE_PINPOINT_TILE_URL` can configure another compatible raster source; update attribution for a different provider.

Selecting a card highlights and centers its numbered marker; selecting a marker selects the corresponding result. “Search this area” sends a bounded server query. Mobile users switch between map and list. Contributors click or drag a pin, or enter coordinates directly. Leaflet owns its component's internal DOM, and component teardown removes its map and resize observer.

Automated pan/zoom tests explicitly use `VITE_PINPOINT_TILE_URL=disabled` through `SampleBrowserSession` to avoid fetching external tiles. This is a test setting, not the shipped default.

## Browser checks and artwork

From the sample collection root:

```sh
npm run build
```

Aligned with the published CLI workflow on
2026-09-12 using `mk_framework` **0.2.5**. This backend is self-contained: local
upload validation, fixtures and `db/seeds.rb` require no repository support files.
The app-level default `bundle exec rake` starts Puma on **3000**; `HOST` and `PORT`
override it. Run `bundle exec rake spec` for isolated checks. Tests ignore
`DATABASE_URL`; development keeps `sample_app13.db`. Migrations and seeds run only
through explicit tasks.

From the parent repository, `bundle exec rake` checks all backends and
`bundle exec rake 'start_app[13]'` starts this pair at
`http://127.0.0.1:5193/` with API port **9413**. Startup does not migrate or seed.

Seeding preserves the existing per-record guards and transaction, adding missing
illustrative fixtures without rewriting existing records.
