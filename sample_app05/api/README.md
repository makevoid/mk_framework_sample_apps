# Kanban API with nested comments

A runnable MK Framework sample using the `mk_framework` gem (`~> 0.2.5`) from RubyGems.
Its Ruby namespace is `SampleApp5` and its Rack entrypoint is `SampleApp5::App.app`.
It follows App 22’s self-contained CLI structure.

## Setup and tests

From this directory:

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake routes
bundle exec rspec
```

Migrations are explicit; loading the application does not create tables. The default
SQLite database remains `kanban2.db` inside this directory. Datetimes use UTC. `DATABASE_URL`, `DB_POOL_SIZE`, and
`DB_POOL_TIMEOUT` configure deployment connections. Tests always use private
in-memory databases, apply migrations there, and never open a development database.

After migration, `bundle exec rake` (or `bundle exec rake dev`) starts Puma on
`http://127.0.0.1:3000`. `HOST` and `PORT` override the bind. Use
`bundle exec rake spec` for tests. The repository’s `start_app[5]` task still
starts the paired frontend and API on their numbered ports.

`bundle exec rake db:seed` explicitly loads the app’s local illustrative fixtures
only when the main table is empty. Boot and development tasks never migrate or
seed. The app does not depend on shared repository setup or seed helpers.

## Endpoints

| Method | Path | Action |
| --- | --- | --- |
| GET / HEAD | `/cards` | List |
| POST | `/cards` | Create |
| GET / HEAD | `/cards/:id` | Show |
| PATCH / PUT | `/cards/:id` | Update supplied fields |
| DELETE | `/cards/:id` | Delete with model hooks |

The compatibility routes `POST /cards/:id` and `POST /cards/:id/delete`
remain available. Lists use `limit` (default 25, max 100) and `offset` (max 10,000).
JSON bodies must be objects. Only fields declared through `r.input.permit` reach
models. Validation errors return 422; missing resources return 404.

Comments support full CRUD under `/cards/:card_id/comments` and
`/cards/:card_id/comments/:id`. Member queries are scoped through their URL
parent, including updates and deletes. Child creation uses the URL parent ID even
when the client supplies a different one. Foreign keys enforce cascading deletion.

For compatibility, `/comments/:id` exposes show/update/delete with the same standard
verbs and POST aliases. There is no parentless `/comments` collection. These APIs
are public examples; add authentication and authorized parent datasets before using
them for private or multi-tenant data. URL nesting alone is not authorization.

Card index and nested comment index return raw arrays. Card writes return
`{message, card}`; comment writes return `{message, comment}`. Comment show
returns a raw comment object. Parent show responses contain a `card` object and a bounded `comments` array.
The same pagination settings apply to the embedded comments.

## Architecture

Controllers validate input, scope queries, and return prepared records. Framework
dispatch saves create/update results, destroys delete results with hooks, and
converts records and collections to raw hashes/arrays. Handlers filter and format
that data without querying or writing to the database. Models use Sequel;
CRUD samples maintain timestamps through its timestamps plugin. Request specs also
boot through the real `config.ru` from a different working directory.

## Production desk extension — 2026-09-12

`002_workspace.rb` adds public editable `deliverable` (Design, Editorial, Film or
Digital; default Design), `due_on` (ISO calendar date or empty string), `blocker`
(up to 500 characters), and booleans `brief_ready`, `proof_ready`, `approved`
(default false). Partial card updates and nested comments retain their contracts.
Existing cards keep titles, descriptions, statuses and comments.

`POST /deliveries` accepts integer `card_id`. An immediate transaction verifies
all three readiness booleans and an empty/whitespace-only blocker, then sets Done.
The response is `{card: {...}}`, HTTP 200. Missing cards return 404; unmet checks
return 409 without changing the ticket. Repeating successful delivery is idempotent
and does not change its timestamp. Controllers own the transaction and return raw
attributes; the handler performs no persistence.

The frontend uses this checked action for delivery. The older general card-status
API deliberately remains compatible and can still write Todo/In Progress/Done;
it is not a restricted audit or approval system. Reopening for revisions and
returning to the queue use ordinary card updates. The job sheet orders dated work
first and derives open/blocked/ready/past-due/delivered views from loaded tickets.
No reminders, outbound messages or external production service were added.
The explicit seed has date-relative, varied production examples and still leaves
nonempty collections untouched. Apply `db:migrate` explicitly before startup.
