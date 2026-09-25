# Weather API

A runnable MK Framework sample using the `mk_framework` gem (`~> 0.2.5`) from RubyGems.
Its Ruby namespace is `SampleApp6` and its Rack entrypoint is `SampleApp6::App.app`.
It follows App 22’s self-contained CLI structure.

## Setup and tests

Ruby 3.3 or newer is required by the Excon HTTP client.

From this directory:

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake routes
bundle exec rspec
```

Migrations are explicit; loading the application does not create tables. The default
SQLite database remains `weather.db` inside this directory. Datetimes use UTC. `DATABASE_URL`, `DB_POOL_SIZE`, and
`DB_POOL_TIMEOUT` configure deployment connections. Tests always use private
in-memory databases, apply migrations there, and never open a development database.

After migration, `bundle exec rake` (or `bundle exec rake dev`) starts Puma on
`http://127.0.0.1:3000`. `HOST` and `PORT` override the bind. Use
`bundle exec rake spec` for tests. The repository’s `start_app[6]` task still
starts the paired frontend and API on their numbered ports.

`bundle exec rake db:seed` explicitly loads the app’s local illustrative fixtures
only when the main table is empty. Boot and development tasks never migrate or
seed. The app does not depend on shared repository setup or seed helpers.
Weather seeds contain eight illustrative three-hour periods for Zurich, Lisbon
and Kyoto, starting at seed time and cached for one hour. No upstream call is made.

## Endpoints

| Method | Path | Action |
| --- | --- | --- |
| GET / HEAD | `/weather` | List cached locations with pagination |
| GET / HEAD | `/weather/:location` | Fetch or reuse a one-hour cache entry |

Set `OPENWEATHERMAP_API_KEY` for live requests. The app does not read personal key
files. An uncached request without a key returns 503. Unknown locations return
404; upstream failures return a sanitized 502. Connect/read/write deadlines are
3/5/5 seconds. Cache refresh uses a unique location index and atomic upsert.

Responses use `forecast`, containing eight three-hour periods (24 hours), plus
`location`, `fetched_at`, and `cache_expires_at`. Timestamps include a timezone.
The old `hourly_forecast` field was inaccurate and has been removed.

Tests stub HTTP with WebMock, check the exact query parameters, use a dummy key,
and prohibit network connections. They exercise fresh/expired cache, missing keys,
upstream errors, formatting, and pagination without sleeping or random data.

## Architecture

Both controllers directly subclass `MK::Controller`. Index uses `r.page` and an
ID-ordered, bounded dataset. Show retains the atomic cache upsert and returns the
selected weather record. These read actions are materialized without lifecycle
saves; handlers format the raw data without querying or writing to the database.
The index returns a raw array of cached location metadata, including `is_cached`.
Request specs also boot through the real `config.ru` from a different working directory.
