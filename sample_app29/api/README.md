# Plotshare — community allotment planner

App 29 implements shortlist idea 55 with the published `mk_framework` **0.2.5**.
Fourteen models and reversible migrations, 61 controllers and 61 response-only
handlers cover a shared garden, seasonal allocations, crop history and water.
The paired [MkFrame frontend](../ui/README.md) is a cream, olive and
vermilion garden almanac with eight local Sunburst xhigh images.

## Run and check

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed       # explicit, optional fictional demo; idempotent
bundle exec rake spec         # 37 isolated HTTP examples
```

From the collection root, `bundle exec rake` runs every API request suite; `npm run build` from the repository root validates the UI collection.
Start the pair with `bundle exec rake 'start_app[29]'`: frontend
**http://127.0.0.1:5209/**, API **http://127.0.0.1:9429/**. Start tasks do not migrate
or seed. Direct backend: `bundle exec rake dev`, with `HOST` / `PORT` overrides.
`DATABASE_URL` defaults to `sample_app29.db` beside `database.rb`; `DB_POOL_SIZE`
and `DB_POOL_TIMEOUT` configure connections. Tests always use private in-memory
SQLite, independently of `DATABASE_URL`. Datetimes use UTC.

## Workspace and records

This is a local shared workspace with fictional households and no accounts,
private messages, notifications, sensors, irrigation control or forecasts. People
choose allocations; the app verifies the configured constraints. Crop families
and succession rules are illustrative community choices, not agronomic advice.

| Resource | Editable fields and relationships |
| --- | --- |
| `gardens` | `name`, `description`, `width`, `height`; creation makes every cell in a 2–8 × 2–8 grid; dimensions then fixed |
| `bed_cells` | Garden-owned coordinates; edit `kind` (`bed` or `path`) |
| `seasons` | `garden_id`, `year` (2000–2100), `name`; one year per garden, status starts `planning` |
| `households` | `garden_id`, `name`, `description`, `color` (`sage`, `clay`, `lilac`, `ochre`) |
| `applications` | `season_id`, `household_id`, `min_cells`, `max_cells`, nullable `preferred_household_id`, `notes`; one request per household/season |
| `allocation_drafts` | `season_id`, `name`, `explanation` |
| `plot_assignments` | `draft_id`, `household_id`, `title`, `cells` (JSON-array string of distinct positive cell IDs); one plot per household/draft |
| `crop_families` | `garden_id`, `name`, `asset_key`, `notes`; six registered illustrative asset keys |
| `rotation_rules` | `garden_id`, `from_family_id`, `to_family_id`, `severity` (`block`/`warn`), `reason`; unique family pair |
| `planting_plans` | `assignment_id`, `family_id`, `notes`, optional `warning_ack`; one family covers the whole assigned plot |
| `water_quotas` | `season_id`, `week` (1–52), `budget_liters` (1–1,000,000); one allowance per season/week |
| `water_reservations` | Immutable original `quota_id`, `assignment_id`, `liters`, `notes`; version advances with ledger entries |
| `usage_entries` | Immutable `reservation_id`, `kind` (`used`/`released`), `liters`, `notes` |
| `allocation_snapshots` | Immutable `season_id`, `draft_id`, `title`, `manifest`, SHA-256 `fingerprint`; one publication per season |

All resources expose `GET /resource` (`{records, total}`, `limit`/`offset`) and
`GET /resource/:id` (`{record}`). The editable resources except `bed_cells` support
`POST /resource`, `PATCH`/`PUT /resource/:id`, and `DELETE /resource/:id`.
Bed cells are created with the garden and support only member updates.
Reservations, usage entries and snapshots have no direct CRUD writes.

Creates return the raw record with 201; updates return the raw record with 200;
deletes return `{deleted: true}`. Existing records require their integer `version`
for updates/deletes. Typed body fields use JSON numbers, not numeric strings.
Unknown fields are ignored; missing/blank required model fields return 422;
invalid types/bounds return 400, missing references 404, stale versions and
conflicts 409. Text is limited to 20,000 characters. Parent relationships stay
fixed after creation, including garden, season, household, year and week.
Foreign keys protect records with dependencies. Legacy POST update/delete routes
remain available. Handlers only serialize data; domain operations own transactions
and return raw results to avoid duplicate framework persistence.

## Connected plots and publication

A plot needs an application in its draft's season. Cells must be distinct bed
cells from that garden, connected through shared edges. Diagonal contact does not
connect a plot; paths cannot be allocated. Plots cannot overlap within one draft.
A draft plot can start with one cell up to the application's maximum; publication
also enforces each application's minimum. Requested sizes are 1–64 cells.

Preferred neighbors are a soft edge-adjacency preference. The review explains
unmet preferences and unassigned requests. Publishing may intentionally leave
requests unassigned; they remain explicit in the preserved manifest alongside the
allocation's explanation. No automatic fairness/ranking algorithm is implied.

`GET /garden_desk?garden_id=1&season_id=2&draft_id=2` returns the selected workspace:
gardens, current garden, seasons, cells, households, families, rules, snapshots,
selected draft, plots, plans, requests, validation review, previous published
manifest, water summaries and usage. Defaults select the first garden, latest
year and latest draft. A published season always selects its published draft.
Published reviews use the frozen manifest rather than revalidating changed rules.

`POST /actions` with `action: "publish"`, `id` (draft), `version` (draft),
`garden_version`, and `title` validates and publishes the complete season in one
immediate transaction. Configuration and assignment/plan changes advance the
appropriate garden/draft versions. Every plot must satisfy size, connection,
overlap and crop-history rules and have a planting plan. An empty allocation
cannot publish. Seasons publish chronologically; a later publication cannot be
retroactively preceded by an earlier one.

The snapshot freezes garden/cells, households, requests, draft/explanation,
assignments, crop plans/family labels, rotation rules, acknowledged warnings,
neighbor warnings and unassigned applications. The season then becomes
`published`; its applications/drafts/plots/plans are locked. Future garden,
household, crop-family and rule edits cannot rewrite the manifest. The frontend
uses frozen cells, plot owners and crop families in published maps and comparisons.

## Crop history

For every selected plot cell, compare against the **most recent earlier published
season in the same garden**, using its frozen crop-family identity. Current rules
match previous-family → proposed-family pairs. A `block` rejects saving or
publication; a `warn` requires a nonblank `warning_ack`. A changed plot or changed
rule is checked again at publication. The app does not infer unconfigured crop
relationships or enforce multi-year windows. A new draft/alternative family can
resolve a conflict; an existing publication remains unchanged.

## Shared water ledger

All operations use `POST /actions`, integer liters 1–1,000,000 and exact versions:

| Action | Additional fields | Effect |
| --- | --- | --- |
| `reserve` | `id` = quota, `version` = quota version, `assignment_id`, `liters`, `notes` | Reserve from the available allowance for a plot in this season's published allocation |
| `use` | `id` = reservation, `version` = reservation version, `liters`, `notes` | Move unused held liters to used; append a permanent entry |
| `release` | Same as `use` | Return unused held liters to the available pool; append a permanent entry |

Actions return `{record}`. The quota version advances for every reservation or
entry; reservation versions advance on use/release. Duplicate/stale operations
are rejected atomically. Water cannot be reserved before publication or for a
plot in another season or an abandoned draft. A quota cannot shrink below its
used plus held commitments. Weeks are manually numbered simulation periods.

For each reservation: `held = original liters − used − released`.
For each week: `available = budget − used − held`.
Returned liters are already included in available; do not subtract them twice.
Used water never returns to the pool. For example, reserve 600 of 1,000 L, use 200
and return 100: **200 used, 300 held, 500 available, 100 returned cumulatively**.
Usage and release cannot exceed the reservation's unused held balance.

## Seed and verification

Explicit seed creates The Common Patch (6×4, four shared path cells), four
households, six crop families, local succession rules, a preserved 2025 allocation
and a 2026 draft awaiting Noor & Alex's connected plot. The draft's existing crops
rotate from the previous families. Three weekly allowances include a historical
reservation with use and release entries. No real participants or outbound work.
