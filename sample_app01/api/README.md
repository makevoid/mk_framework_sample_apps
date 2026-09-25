# Todo API

A runnable MK Framework sample using the same `mk_framework` gem (`~> 0.2.5`) as sample_app22.
Its Ruby namespace is `SampleApp1` and its Rack entrypoint is `SampleApp1::App.app`.
It follows sample_app22’s CLI layout with a local database connection, Rake tasks,
and direct Rack::Test specs. Each CRUD action has its own controller and handler.

## Setup and tests

From this directory:

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake routes
bundle exec rspec
```

Migrations are explicit; loading the application does not create tables. The default
SQLite database remains `todos.db` inside this directory. Datetimes use UTC.
`DATABASE_URL`, `DB_POOL_SIZE`, and
`DB_POOL_TIMEOUT` configure deployment connections. Tests always use private
in-memory databases, apply migrations there, and never open a development database.

After migration, `bundle exec rake` (or `bundle exec rake dev`) starts Puma on
`http://127.0.0.1:3000`, as in the CLI starter. `HOST` and `PORT` override the bind.
Use `bundle exec rake spec` to run checks without starting the server.
`bundle exec rake db:seed` explicitly loads local illustrative fixtures only when
the todo table is empty. Boot and development tasks never migrate or seed.
The repository’s `start_app[1]` task still selects the paired UI/API ports.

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

Index and show retain the original raw array/object responses for the paired UI.
Writes return `{ todo: { ... }, message: "..." }`. Titles are required and limited
to 100 characters; descriptions are optional, and completed defaults to false.
These are deliberate todo-specific extensions to App 22’s generic starter contract.

## Architecture

Controllers validate input, scope queries, and return prepared records. Framework
dispatch saves create/update results, destroys delete results with hooks, and
converts records and collections to raw hashes/arrays. Handlers filter and format
that data without querying or writing to the database. Models use Sequel;
CRUD samples maintain timestamps through its timestamps plugin. Request specs also
boot through the real `config.ru` from a different working directory.

## Daily agenda extension — 2026-09-12

The paired UI is now a daily planning folio. Existing todo endpoints, envelopes,
legacy routes and record IDs are retained. `002_workspace.rb` adds these public,
editable fields:

| Field | Contract |
| --- | --- |
| `scheduled_on` | ISO calendar date `YYYY-MM-DD`, or empty string for the inbox; default empty |
| `daypart` | `Anytime`, `Morning`, `Afternoon`, `Evening`; default Anytime |
| `minutes` | Integer 5–480; default 25 |

Partial updates preserve omitted fields. Impossible dates, unknown dayparts and
out-of-range estimates return 422 without partial writes. The UI groups a selected
day, totals unfinished minutes and moves inbox plans onto that date. Its focus
timer uses the selected estimate but is local page state, not a persisted session.
Existing records migrate into the inbox without changing titles or completion.
The explicit seed has date-relative planning fixtures and still skips nonempty
collections. Apply `bundle exec rake db:migrate` before starting an existing DB.
