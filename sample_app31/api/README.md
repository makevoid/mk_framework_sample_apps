# Aqueduct — a water network sandbox

App 31 implements shortlist idea 63 with published `mk_framework` **0.2.5**.
Twelve models, reversible migrations, 47 controllers and 47 response-only handlers
support fictional directed water networks and reproducible turn-by-turn runs.
The [paired frontend](../ui/README.md) is a bright cobalt canal studio
with nine local Sunburst xhigh architectural miniatures.

## Run and check

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed       # explicit, optional fictional demo; idempotent
bundle exec rake spec         # 41 isolated HTTP examples
```

From the collection root, `bundle exec rake` runs every API request suite. `npm run build` from the repository root checks the UI collection.
Start the pair with `bundle exec rake 'start_app[31]'`: frontend
**http://127.0.0.1:5211/**, API **http://127.0.0.1:9431/**. Start tasks never migrate
or seed. Direct backend: `bundle exec rake dev`, with `HOST` / `PORT` overrides.
`DATABASE_URL` defaults to `sample_app31.db` beside `database.rb`; connection
settings are `DB_POOL_SIZE` and `DB_POOL_TIMEOUT`. Tests use private in-memory
SQLite. Datetimes use UTC.

This is a local shared sandbox with fictional places and manually entered abstract
water units. It has no pressure physics, real infrastructure control, live sensor
feeds or engineering recommendations. The policy describes a toy allocation
system; no optimal distribution or physical simulation is implied.

## Records and HTTP contract

| Resource | Fields and role |
| --- | --- |
| `networks` | `name`, `description`; an invented water workspace |
| `scenario_revisions` | `network_id`, `title`, `description`; an editable network plan |
| `water_nodes` | `revision_id`, stable `key`, `name`, `kind` (`source`, `reservoir`, `junction`, `consumer`), `x`, `y`, `description` |
| `channels` | `revision_id`, `from_node_id`, `to_node_id`, `name`, `capacity`, `loss_pct`; directed unique endpoint pair |
| `reservoirs` | `node_id`, `capacity`, `initial_units`; one storage definition per reservoir node |
| `demand_profiles` | `node_id`, `units`; one constant demand per consumer node |
| `allocation_rules` | `channel_id`, `priority`; one optional priority per channel |
| `simulation_runs` | `network_id`, `revision_id`, `title`, frozen `manifest`, SHA-256 `fingerprint`, `turn`, `status` |
| `turn_inputs` | `run_id`, `number`, canonical JSON `inputs`, whole-network totals and a per-node JSON `ledger` |
| `flow_entries` | `turn_id`, frozen `channel_id`, gross `sent`, net `received`, `lost` |
| `storage_states` | `turn_id`, stable `node_key`, `opening`, `closing` |
| `shortage_events` | `turn_id`, stable `node_key`, `demand`, `delivered`, positive `unmet` |

Every resource has `GET /resource` (`{records, total}`, `limit`/`offset`) and
`GET /resource/:id` (`{record}`). The first seven resources support POST create,
PATCH/PUT member update and DELETE member delete. Legacy POST member updates and
deletes remain available. Runs and all results are read-only through CRUD; use
actions to start, advance, finish or branch.

Creates return raw records with 201, updates raw records with 200, and deletes
`{deleted: true}`. Updates/deletes require the current integer `version`. Parent
relationships cannot move after creation; node keys and kinds are also fixed.
Scenario versions advance for every change to their nodes, channels, storage,
demand and priorities. Foreign keys protect records with dependencies; remove
configuration and channels before deleting their nodes. A scenario referenced by
a run remains protected, while its live contents can be edited independently of
the frozen run. Result channel IDs refer to the frozen manifest rather than a
mutable current channel record.

Body fields use strict JSON types. Unknown fields are ignored. Text is bounded to
20,000 characters. Missing references return 404; invalid types/bounds 400; stale
versions, cycles, scope violations and dependencies 409; missing model-required
fields 422. Writes require `application/json`. Controllers/domain operations own
immediate transactions and return raw results; handlers only serialize them.

## Bounded network design

A scenario supports up to 24 nodes and 64 channels. Node keys contain 1–32 lowercase
letters, digits, underscores or hyphens, beginning with a letter; they are unique
within a scenario. Position uses integer percentages 5–95 on the diagram. Channels
need different endpoints in the same scenario. Sources have no incoming channels;
consumers have no outgoing channels. A proposed directed cycle is rejected before
any write or version change. Reversed edges are distinct directions and cannot
create a cycle.

Channel/storage capacities are 1–1,000,000 whole units. Initial storage is between
zero and capacity. Consumer demand is 0–1,000,000 units each turn. Channel loss is
0–100 percent. Priority is 1–100, with smaller numbers served first. Unconfigured
channels use 50. A run requires at least one source and one consumer, with a storage
definition for every reservoir and a demand profile for every consumer. Isolated
consumers are allowed and receive shortages; disconnected sources spill their
unused inflow.

## Frozen runs and atomic turns

All actions use `POST /actions` and return `{record}` with 201:

| Action | Input beyond `action` | Effect |
| --- | --- | --- |
| `start` | `id` = scenario revision, its `version`, `title` | Validate configuration and freeze a new run at turn zero |
| `advance` | `id` = run, its `version`, `inputs` = JSON-object string | Resolve and save the next turn once |
| `finish` | `id` = run, its `version` | Finish a run after at least one resolved turn |
| `branch` | `id` = saved run, `title` | Copy its exact original scenario and starting storage into a new editable revision |

A manifest freezes the policy identifier (`topological-priority-v1`), network,
scenario, nodes, channels, storage, demand, allocation rules and node resolution
order. Edits to the working scenario cannot change an existing run. Branching uses
that frozen original configuration, including **original initial storage**, not
the run's closing storage. Node keys stay aligned, while copied database IDs are
new. Run creation and branching are atomic.

Turn input uses every frozen source key exactly, with integer amounts 0–1,000,000.
For the demo, send `inputs: "{\"spring\":10}"`. Enter zero explicitly for no inflow.
Extra keys, missing sources, negative values and fractional units are rejected.
Input keys are sorted before storage so comparisons ignore JSON object ordering.
A version protects the whole turn against duplicate/stale submission. Each advance
stores its inputs, all flow entries, reservoir states and positive shortages, and
advances the run version in one transaction. A run finishes automatically at turn
120. Closed runs cannot advance or be reopened; a new run can replay the scenario.

## Resolution policy and conservation

1. Topologically order nodes; ties use stable node keys. This order is frozen.
2. A node has all received upstream water, plus source input or opening reservoir
   storage as appropriate. Upstream flow arrives within this same turn.
3. Consumers take the smaller of available water and their configured demand.
   Unmet demand becomes a shortage; consumers are terminal.
4. Fill outgoing channels in ascending priority order, breaking ties by destination
   key. Each takes the smaller of available water and its gross capacity. Loss is
   `floor(sent × loss_pct / 100)`; the remaining units reach the downstream node.
5. A reservoir stores remaining water up to capacity. Water left anywhere else,
   or above reservoir capacity, spills. No evaporation or other loss is implied.

This is a greedy **capacity-first** rule. It does not reserve water in anticipation
of future turns or reduce an upstream transfer to match downstream demand.
Changing priorities can favor a branch, and excess at a consumer spills rather
than flowing back. These choices are explicit in the UI's policy inspector.

For every turn:

`opening storage + external inflow = delivered + channel loss + spill + closing storage`

Water sent along a channel is internal transfer, not a new inflow. A node's ledger
records channel loss within its gross sent amount; do not subtract that loss again
from its local balance. The whole-network equation counts it once. A failed
conservation check aborts the entire turn.

`GET /water_desk?network_id=1&revision_id=1&run_id=1&turn=2&compare_id=2`
returns the workspace, revisions, runs, selected live/frozen map, configuration
errors, complete turn history, selected turn and its flow/storage/shortage rows.
Omit `run_id` for the live scenario; omit `turn` for the latest saved turn; zero
shows starting storage. Defaults select the first network and latest revision.
Run/comparison records are scoped to the selected network. Reads use a consistent
transaction. Comparison totals cover each entire run; `same_inputs` is true only
for nonempty runs with identical ordered source inputs and equal turn counts.
Other configuration may differ and is visible in each frozen run.

## Seed and verification

The Saffron Valley has a source feeding a 40-unit cistern with 12 initial units.
Two neighborhoods each need six units per turn. The source canal carries 20 units
and loses 10 percent; the neighborhood branches carry six and two units. Explicit
seed saves three dry turns with ten units arriving at the source each time.

The baseline delivers **24**, loses **3**, leaves **12 unmet**, and closes with
**15** stored. Branch the original scenario and widen the eastern channel to six.
The same three dry turns deliver **36**, lose **3**, leave **zero unmet**, and close
with **3** stored. Both balance against 12 starting + 30 arriving units. The parent
run remains unchanged after branching and subsequent live edits.
