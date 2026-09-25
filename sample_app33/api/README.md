# Gridlight — neighborhood energy sandbox

Gridlight is App 33 / idea 73: a fictional neighborhood's 24-hour energy day.
Author generation and household demand, schedule flexible tasks, configure one
shared battery, and compare preserved runs. The paired MkFrame frontend is
[`../ui`](../ui/README.md).

This is an aggregate toy using whole abstract energy units and fixed one-hour
intervals, numbered **0–23**. It does not model electrical networks, tariffs,
weather forecasts, equipment control or installation sizing.

## Run and verify

Uses published `mk_framework` **0.2.5** (`~> 0.2.5`, locked), Ruby 4.0.2 and SQLite.
From this directory:

```sh
bundle install
bundle exec rake db:seed       # explicit migration + guarded demo seed
bundle exec rspec              # isolated in-memory HTTP tests
```

From the collection root:

```sh
bundle exec rake              # every API request suite
npm run build                 # build every UI
bundle exec rake 'start_app[33]'
```

UI: **http://127.0.0.1:5213/**. API: **http://127.0.0.1:9433/**.
Start tasks never migrate or seed. `DATABASE_URL` overrides this app's local DB.
Migrations are reversible. The focused suite has **53 explicit HTTP examples**.

## Data and API

All writes require `Content-Type: application/json`. Every response is `no-store`.
Standard index returns `{records, total}` with bounded `limit`/`offset`; show returns
`{record}`. Configuration create/update returns the raw record, create status 201;
delete returns `{deleted: true}`. PATCH and PUT are supported, as are retained
`POST /resource/:id/update` and `POST /resource/:id/delete` compatibility routes.
Updates and deletes require the exact integer `version`. Parent identities cannot
be reassigned. Text is bounded to 20,000 characters. Invalid input is 400/422,
missing records 404, stale/conflicting state 409, unsupported history writes 405.

Thirteen models and reversible migrations, **55 controllers and 55 response-only
handlers**. Configurations use the following standard CRUD resources:

| Resource | Writable fields and constraints |
| --- | --- |
| `neighborhoods` | `name`, `description` |
| `scenario_revisions` | `neighborhood_id`, `title`, `description`; branch provenance `parent_run_id` is read-only |
| `generators` | `revision_id`, `key`, `name`, `kind` (`solar`, `wind`); max 8 per scenario |
| `supply_profiles` | `generator_id`, `units`: a **JSON string** containing exactly 24 integers, each 0–1,000,000; one per generator |
| `loads` | `revision_id`, `key`, `name`, `kind` (`fixed`, `flexible`), `priority` 1–100 (default 50), `units`, `description`; max 12 per scenario. Fixed loads require a JSON-string hourly profile; flexible loads require `units: null` |
| `task_windows` | `load_id` (flexible only), `earliest`, `latest`, `scheduled_start`, `energy_units` 1–1,000,000; hours 0–23, `earliest ≤ scheduled_start ≤ latest`; one per load |
| `battery_definitions` | `revision_id`, `name`, `capacity` 1–1,000,000, `initial_units` 0–capacity, `charge_limit`, `discharge_limit` 0–1,000,000, `charge_efficiency`, `discharge_efficiency` 1–100; one per scenario |
| `dispatch_policies` | `revision_id`, `minimum_reserve` 0–capacity, `notes`; battery required, one policy per scenario |
| `battery_schedules` | `revision_id`, `interval` 0–23, `mode` (`charge`, `discharge`, `idle`), `units`; one override per hour. Idle is exactly zero; other modes require positive units within the corresponding static limit |

Generator/load keys use 1–32 lowercase letters, digits, `_` or `-`, starting with a
letter; keys and kinds are fixed after creation and keys are unique per scenario.
Foreign keys restrict deleting records with dependents. Configuration mutations
increment the owning revision version, including profile/window changes. Revision
updates increment their own version once. Neighborhood version tracks its own
edits. Deletion failures roll back version changes.

Read-only index/show resources: `simulation_runs`, `interval_states`,
`energy_ledger_entries`, `task_states`. Runs retain frozen JSON manifests and SHA-256
fingerprints. Interval numbers are unique per run; task and ledger rows are unique
per interval/key. No history update/delete route exists. `parent_run_id` is trusted
branch provenance written only from a looked-up, undeletable run; it deliberately
avoids a circular migration foreign key.

### Workspace and actions

`GET /energy_desk` takes optional integer query parameters `neighborhood_id`,
`revision_id`, `run_id`, `compare_id`, `interval` (zero IDs mean omitted). It returns
neighborhood/revision/run selectors plus `map`, `errors`, `intervals`,
`selected_interval`, `ledger`, `tasks`, and optional `comparison`. Run and comparison
records must belong to the selected neighborhood. The default is the first
neighborhood's latest editable revision. A saved run uses its frozen `map`; the
working `revision` selector can point to another revision. Only resolved hours can
be selected; otherwise the last resolved hour is shown. Empty databases return an
empty workspace without creating records.

`POST /actions` accepts the following JSON bodies and returns `{record}` / 201:

```json
{"action":"start","id":1,"version":1,"title":"A named day"}
{"action":"advance","id":2,"version":1}
{"action":"resolve_day","id":2,"version":2}
{"action":"branch","id":1,"title":"Another possibility"}
```

- **start**: `id` is a revision. Requires at least one generator and load, all
  supply profiles and flexible windows, one battery and a policy. Resolves all 24
  hours privately in memory to reject impossible future overrides **before any
  run/result is stored**, then freezes inputs and original storage. Configuration
  changes since the displayed revision version reject a stale start.
- **advance**: `id` is a running run. In one immediate transaction, resolves one
  hour, creates its interval/ledger/task rows, and advances run count/version.
  Returns the interval record. Hour 23 finishes the run.
- **resolve_day**: resolves every remaining hour in one outer transaction and
  returns the updated run. Replays/stale versions cannot duplicate results.
- **branch**: copies a run's original manifest into a new editable revision with
  remapped record IDs and stable source/load keys. It copies **original starting
  storage**, not end storage or live edited configuration. No existing run changes.

Comparison returns `other`, `first`, `second`, both interval arrays, `same_supply`,
`same_horizon`, and `same_inputs`. Supply compares stable generator keys plus the
exact 24 values; horizon compares equal, nonempty resolved-hour counts.
`same_inputs` is their conjunction: **it does not mean all storage, demand and
policy inputs are identical**. Each summary includes generation, deliveries,
losses, curtailment, fixed unmet demand, deadline task unmet energy, starting/closing
storage, and resolved hours. Cross-neighborhood comparison is rejected.

## Dispatch policy: `priority-supply-first-v1`

At each hour, sum frozen generation profiles. Fixed loads request their hourly
amount. Eligible flexible loads request their remaining task energy. Order all
loads by ascending priority, then stable key; partial delivery is allowed.

Automatic battery dispatch:

1. When generation covers all requests, charge from surplus. Gross input is the
   minimum of surplus, hourly charge limit, and `ceil(headroom × 100 / efficiency)`.
   Stored energy is `floor(gross input × efficiency / 100)`; the difference is loss.
2. When generation is short, withdraw at most the hourly discharge limit, storage
   above reserve, and `ceil(shortfall × 100 / efficiency)`. Usable output is
   `floor(withdrawal × efficiency / 100)`; the difference is loss.
3. If rounding would yield zero usable units, an automatic transfer idles instead.
   Only one battery direction operates per hour. Available energy is allocated to
   ordered loads. Any unused amount is explicitly curtailed.

A manual **charge** requests exact gross input, must fit surplus after *all*
requests, input limit and capacity, and must store at least one unit. Manual
**discharge** requests exact storage withdrawal, must fit storage above reserve and
withdrawal limit; its usable output may round to zero, with all withdrawal counted
as loss. Excess output is curtailed. Manual **idle** uses no battery. Impossible
instructions reject the start; none are silently clamped. Editing battery limits
can invalidate existing overrides, which start preflight checks again.

Every resolved hour enforces:

```text
opening storage + generation = delivered + conversion losses + curtailment + closing storage
```

A flexible task consumes nothing before scheduled start or after its inclusive
latest hour. Partial progress carries within its window. Its states explain
`deferred`, `pending`, `working`, `completed`, and `expired`. Completion requires all
energy to arrive in-window. Aggregate `task_unmet` counts remaining energy **once
at the deadline**; later expired hours do not repeat it. Fixed unmet demand counts
each hour. Per-load ledger `unmet` is that hour's unserved request, which may repeat
while a task remains eligible: **do not sum it as deadline unmet energy**.

## Seed and comparison

Explicit seed creates Sunward neighborhood and “The evening squeeze”: a solar
profile, constant one-unit wind supply, a household demand profile and a 12-unit
studio task allowed 09:00–21:00, initially scheduled at 19:00. Battery capacity 16,
initial storage 4, charge input limit 8, withdrawal limit 6, efficiencies 80%/80%,
reserve zero. The baseline is preserved with all 24 hours resolved.

| Total | Baseline / 19:00 | Branch with studio at 11:00 |
| --- | ---: | ---: |
| Generated | 138 | 138 |
| Starting storage | 4 | 4 |
| Delivered | 58 | 70 |
| Conversion losses | 9 | 9 |
| Curtailed | 75 | 63 |
| Closing storage | 0 | 0 |
| Fixed demand unmet | 10 | 10 |
| Task energy missed at deadline | 12 | 0 |

The branch is made through the UI; the ordinary seed retains just the baseline.
Moving the task improves its completion without claiming to solve the household
shortfall. A six-unit manual withdrawal at hour **20** is statically within limits
but impossible after earlier dispatch drains storage; preflight rejects it.
