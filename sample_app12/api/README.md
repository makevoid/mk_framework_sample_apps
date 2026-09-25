# Reboot Market — Sample 12

A local used-electronics marketplace built with published `mk_framework` 0.2.5, Sequel and SQLite. Paired MkFrame/Pug frontend: `../ui`.

Open http://127.0.0.1:5180/sample_app12/ui/ with the collection running. Backend port: 9412. All listings and product specifications are fictional demo data; artwork is illustrative. Buyers and sellers arrange local pickup through a private local inbox. There are no payments, shipping, email, SMS or live-chat services.

## Run and verify

```sh
bundle install
bundle exec rake db:seed    # explicit migrations + idempotent demo seed
bundle exec rake spec      # isolated request tests
bundle exec rake routes
PORT=9412 bundle exec rake dev
```

From the parent sample repository, `bundle exec rake` checks every backend and `bundle exec rake dev` starts the collection. The default task here starts Puma on port 3000; use `rake spec` for tests. `DATABASE_URL` overrides the local database location. Boot never creates tables or seeds records; tests always use a private in-memory database.

## Demo accounts

| Account | Email | Password |
| --- | --- | --- |
| Seller | seller@reboot.test | seller122334 |
| Buyer | buyer@reboot.test | buyer122334 |
| Administrator | admin@reboot.test | admin122334 |

New registrations create member accounts with buying and selling access. Passwords are salted PBKDF2-SHA256 hashes; sessions use random tokens stored as hashes, expire after eight hours, and revoke on logout. Cookies are HttpOnly and SameSite Strict, and Secure on HTTPS. Writes require JSON. Authentication attempts are rate limited.

## API contract

All writes use `Content-Type: application/json`. Lists return named arrays, `total`, `limit` and `offset` (default 25, maximum 100). Create responses are 201; session login and other successful actions are 200. PATCH and PUT work, along with generated legacy POST member updates and POST deletion routes.

| Resource | Behavior |
| --- | --- |
| `GET /catalog` | Category-to-specification fields, conditions, towns and current brands |
| `GET /listings`, `GET /listings/:id` | Public published, reserved and sold listings; private notes/account information omitted |
| `GET /manage_listings`, `GET /manage_listings/:id` | Owner-scoped listings; administrators can inspect all |
| `POST /manage_listings`, `PATCH /manage_listings/:id` | Transactional listing/spec/photo writes and explicit status transitions |
| `GET /sessions`, `POST /sessions`, `DELETE /sessions/current`, `POST /accounts` | Local authentication and registration |
| `POST /uploads`, `GET /uploads/:token` | Local PNG/JPEG/WebP blobs, up to 5 MB each; authenticated upload and owner-validated attachment |
| `GET /favorites`, `POST /favorites`, `DELETE /favorites/:listing_id` | Persistent per-member favorites; hidden/unpublished items are omitted |
| `GET /saved_searches`, `POST /saved_searches`, `DELETE /saved_searches/:id` | Owner-scoped named filter sets, up to 30 |
| `GET /inquiries`, `POST /inquiries`, `PATCH /inquiries/:id` | Buyer inquiry and seller reply; visible only to the participants, including when a listing is sold or hidden |
| `POST /reports` | Authenticated report submission with `listing_id` and `reason` |
| `GET /reports`, `PATCH /reports/:id` | Administrator-only report review; mark resolved or dismissed |

Listing filters combine `q`, `category`, `brand`, `town`, `condition`, `min_price` and `max_price`. API price bounds use integer CHF cents; the UI accepts CHF. Managed lists also filter `status`. Prices are nonnegative integer cents up to CHF 100,000.

A listing includes `title`, `description`, `category`, `brand`, `price_cents`, `condition`, `town`, `neighborhood`, `pickup`, `status`, a category-specific `specs` object, and one to six distinct `photos`. New photos must be the current account's `/uploads/:token` URLs; existing seed art can be retained. Phone/tablet battery health must be 1–100 percent. Unknown/missing specification fields are rejected.

Members save drafts or submit pending listings. Administrators publish, reject or hide listings. Sellers can reserve and sell approved items; changing public content sends it back for review. Sold items can be reopened through a draft or new review. State-only reserved/sold changes do not trigger review. Other users cannot edit or attach someone else's uploads. The first version retains listings for inquiry history rather than deleting them.

The frontend compares up to three public listings and retains those IDs in session storage across reloads. Favorites and saved searches are stored in SQLite. Uploaded images and inquiry text are local; no outbound message is sent.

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
`DATABASE_URL`; development keeps `sample_app12.db`. Migrations and seeds run only
through explicit tasks.

From the parent repository, `bundle exec rake` checks all backends and
`bundle exec rake 'start_app[12]'` starts this pair at
`http://127.0.0.1:5192/` with API port **9412**. Startup does not migrate or seed.

Seeding preserves the existing per-record guards and transaction, adding missing
illustrative fixtures without rewriting existing records.
