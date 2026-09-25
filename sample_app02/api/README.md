# Todo API with validation

A runnable MK Framework sample using the same `mk_framework` gem (`~> 0.2.5`) as sample_app22.
Its Ruby namespace is `SampleApp2` and its Rack entrypoint is `SampleApp2::App.app`.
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
The repository’s `start_app[2]` task still selects the paired UI/API ports.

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

## Ritual garden extension — 2026-09-12

The original todo resource remains compatible. `002_workspace.rb` adds public
`weekly_goal` (integer 1–7, default 3) and `cue` (string up to 200 characters,
default empty). The frontend uses `completed` as a pause flag: paused rituals retain
history and can be restored. `003_checkins.rb` adds dated check-ins with a unique
`todo_id/day` constraint and cascading deletion through the parent todo.

| Method | Endpoint | Behavior |
| --- | --- | --- |
| GET | `/checkins?from=YYYY-MM-DD&to=YYYY-MM-DD` | `{checkins: [...]}`, ordered by day/ID; optional inclusive range, standard bounded limit/offset |
| POST | `/checkins` | Integer `todo_id`, ISO `day`; creates `{checkin: {...}}`, HTTP 201 |
| DELETE | `/checkins/:id` | Undo one check-in; returns `{checkin: {...}}`, HTTP 200 |

Check-ins reject impossible or future dates, paused parents and duplicates with
422, and missing parents with 404. Dates use the local server calendar, matching
the intended local single-user deployment. The UI browses whole Monday–Sunday
weeks and counts goal progress independently from pause state. No accounts,
notifications or outbound messages were added. Explicit seeds populate new empty
collections with ritual examples and dated history; existing collections are left
unchanged. Apply explicit `db:migrate` before startup.
