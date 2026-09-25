# Todo API with custom responses

A runnable MK Framework sample using the `mk_framework` gem (`~> 0.2.5`) from RubyGems.
Its Ruby namespace is `SampleApp3` and its Rack entrypoint is `SampleApp3::App.app`.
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
SQLite database remains `todos.db` inside this directory. Datetimes use UTC. `DATABASE_URL`, `DB_POOL_SIZE`, and
`DB_POOL_TIMEOUT` configure deployment connections. Tests always use private
in-memory databases, apply migrations there, and never open a development database.

After migration, `bundle exec rake` (or `bundle exec rake dev`) starts Puma on
`http://127.0.0.1:3000`. `HOST` and `PORT` override the bind. Use
`bundle exec rake spec` for tests. The repository’s `start_app[3]` task still
starts the paired frontend and API on their numbered ports.

`bundle exec rake db:seed` explicitly loads the app’s local illustrative fixtures
only when the main table is empty. Boot and development tasks never migrate or
seed. The app does not depend on shared repository setup or seed helpers.

## Endpoints

| Method | Path | Action |
| --- | --- | --- |
| GET / HEAD | `/todos` | List |
| POST | `/todos` | Create |
| GET / HEAD | `/todos/:id` | Show |
| PATCH / PUT | `/todos/:id` | Update supplied fields |
| DELETE | `/todos/:id` | Delete with model hooks |

The compatibility routes `POST /todos/:id` and `POST /todos/:id/delete`
remain available. Lists use `limit` (default 25, max 100) and `offset` (max 10,000).
JSON bodies must be objects. Only fields declared through `r.input.permit` reach
models. Validation errors return 422; missing resources return 404.

The index response wraps records in `todos` alongside `custom_field`. Create
and delete responses also demonstrate application-specific envelope fields.

## Architecture

Controllers validate input, scope queries, and return prepared records. Framework
dispatch saves create/update results, destroys delete results with hooks, and
converts records and collections to raw hashes/arrays. Handlers filter and format
that data without querying or writing to the database. Models use Sequel;
CRUD samples maintain timestamps through its timestamps plugin. Request specs also
boot through the real `config.ru` from a different working directory.

## Experiment lab extension — 2026-09-12

`002_workspace.rb` adds public editable fields to the existing todo resource,
preserving its custom response envelopes, legacy routes and CRUD behavior:

| Field | Contract |
| --- | --- |
| `impact` | Integer 1–5; default 3 |
| `effort` | Integer 1–5; default 3 |
| `confidence` | Integer 0–100; default 50 |
| `hypothesis` | String up to 2,000 characters; default empty |

The frontend calculates rounded priority as `impact * confidence / effort`, sorts
descending with ID as a stable tie-breaker, and offers an impact/effort matrix.
High impact means 4–5; small effort means 1–2. Scores are estimates, not predictions.
`completed` represents a concluded experiment; reopening preserves the estimates
and hypothesis. Invalid bounds are rejected before any write, including zero
effort. The seed now contains different example hypotheses across the quadrants,
but retains the nonempty-collection guard. Apply explicit `db:migrate` before
starting an existing database.
