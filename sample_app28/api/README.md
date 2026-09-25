# Biome — App 28 / idea 54

A miniature ecosystem sandbox with fictional species, a painted habitat grid,
immutable starting scenarios, reproducible integer simulation and historical
branches. This is an educational toy; its rules do not predict real ecosystems.

## Backend

Published `mk_framework` **0.2.5**. Ten models/reversible migrations and explicit
controllers/response-only handlers. Start tasks never migrate or seed; run
`bundle exec rake db:seed` explicitly in this directory. Tests use a private
in-memory database. `DATABASE_URL` overrides the local `sample_app28.db`.

JSON resource lists return `{records, total}` with bounded `limit`/`offset`;
individual reads return `{record}`. Standard creates/updates return raw records;
workflow actions return `{record}`. Writes require JSON and typed allowlisted
fields. Editable records require current integer `version`; stale writes return
409. PATCH, PUT and legacy POST member update/delete routes are supported.

| Resource | Contract |
| --- | --- |
| `worlds` | Create/read/update/delete name, description and 2–6 by 2–6 dimensions; creates the full grid atomically; dimensions remain fixed |
| `habitat_cells` | Read/update habitat and `populations` JSON-object string mapping species IDs to nonnegative counts |
| `species` | CRUD world, name, description, producer/consumer role, `habitats` JSON-array string and registered local illustration key; at most six per world |
| `feeding_rules` | CRUD one prey species and integer demand 1–10 per consumer; same world, no self-feeding or cycles |
| `rule_revisions` | Create/read immutable title, integer growth/birth/mortality/migration percentages 0–100 and meadow capacity 10–10000 |
| `scenario_snapshots` | Read immutable world, cells, species, feeding rules, exact rule revision, algorithm version and fingerprint |
| `runs` | Read scenario, seed, current absolute season, version and optional parent/branch season |
| `interventions` | Read append-only queued population/food-shortage changes and their explanations |
| `turn_states` | Read immutable per-cell/per-species populations and state fingerprints |
| `population_events` | Read exact signed changes with phase, cell, species and explanation |
| `GET /observatory?world_id=…&run_id=…` | Complete small-world workspace, selected run/history and comparable series using its exact scenario and seed |

Configuration edits increment the world version. A scenario freeze requires that
version and captures all configuration inside one immediate transaction. Editing
the world later does not modify a scenario, run or prior turn. A species retains
its original world and food-chain role. Referenced feeding/species/world records
and positive initial populations protect deletion. Frozen manifests remain
self-contained even if unused editable configuration is later removed.

`POST /actions` accepts these explicit workflows:

| Action | Inputs and behavior |
| --- | --- |
| `freeze` | `world_id`, world `version`, `rule_revision_id`, `title`; requires a producer, food rules for all consumers, and initial counts within suitable habitat capacity |
| `start` | `scenario_id`, `title`, integer `seed` 0–2147483647; creates run and season zero atomically |
| `advance` | Run `id`, `version`, expected `turn_number`; advances exactly one season and saves all states/events together; rejects duplicate/stale advances |
| `branch` | Parent run `id`, `version`, recorded `turn_number`, `title`; copies that exact state, scenario and seed; preserves the parent and branch point |
| `intervene` | Run `id`, `version`, `kind`, `value`, `reason`; queues one next-season intervention; population additionally needs frozen `cell_id` and `species_id` |

`population` sets an absolute nonnegative count within the cell's frozen capacity.
`shortage` retains `value` percent of all producer populations, 0–100, before the
next season's growth. It is a one-season shock, not a permanent climate parameter.
At most 12 interventions may be queued per next season, applied in recorded order.
They are immutable. A corrective intervention may follow another; no history is
removed. Branches copy a recorded state and seed, not future queued interventions.
Runs end at absolute season 120, including branches.

## Documented simulation

Algorithm `biome-integer-season-sha256-v1` operates in this exact order:

1. Apply queued interventions in ID order.
2. Producers grow by their frozen percentage, up to suitable habitat capacity.
   Zero producer populations do not spontaneously reappear.
3. Consumers feed in food-chain order (lower prey levels first, then species ID
   for equal levels). Each supported individual consumes its whole demand from
   one same-cell prey species. Unsupported individuals die before reproduction.
4. Apply natural mortality to all species. Surviving consumers reproduce;
   newborns first require food in the next season.
5. All species migrate to a seeded orthogonal suitable neighbor. Every outgoing
   amount uses the same pre-migration state; movements apply together.
6. Remove population above each species' independent habitat capacity.

Habitat capacity factors: meadow 100%, woodland 80%, wetland 60%, stone 20% of the
frozen base capacity. Unsuitable habitat capacity is zero. Species capacities are
independent, not a shared biomass budget. Birth/growth/mortality/migration counts
use integer division and a seeded decision for the fractional remainder. The
stable decision is the first 12 hexadecimal digits of SHA-256 over
`seed:season:cell_id:species_id:phase`; remainder comparisons use modulo 100 and
neighbor choices modulo the number of neighbors. Results are deterministic rather
than dependent on Ruby's random-generator implementation. This rounding is not a
binomial population model. Feeding, hunger, habitat and reproduction are purposely
simplified. No real species, climate forecast or ecological advice is represented.

Every nonzero change produces an event; signed deltas reconcile the prior and
next state. State fingerprints compare populations, while scenario fingerprints
identify complete frozen configuration. Comparison groups require one exact
scenario and one seed. A branch's chart begins at its recorded branch season;
missing earlier points are not zeros. Different interventions intentionally make
otherwise comparable branches diverge.

## Frontend, artwork and verification

Run `bundle exec rake 'start_app[28]'` from the samples root, after the explicit
seed task above. Open **http://127.0.0.1:5208/**; API port **9428**. The frontend uses
MkFrame components, a typed API resource, separate Pug views and Tailwind v4. API
requests default to `/api/backend28`; `VITE_SAMPLE_APP28_API_BASE_URL` overrides it.

The dark mint/lilac terrarium workspace includes a textured habitat grid, patch
inspector, recorded-season slider, editable habitat studio, illustrated field
guide, food-chain links, experiment shelf, population curves with count tables,
and an event notebook. Charts connect recorded data; branches begin at their
actual branch season. World/run selectors are controlled. Run deep links resolve
the owning world; selection survives reload. Rejected forms preserve drafts and
contain keyboard focus. Six-column mobile grids use compact count labels.

The fictional demo **The little somewhere** has a 4 × 4 grid, Glowmoss,
Seedhopper, Velvetfox and Poolskimmer, two rule revisions and one starting
scenario. Two runs share seed 280054 and identical seasons 0–4. A third branches
from season 2 and retains 15% of producer food before season 3. One shared local
workspace; no accounts, uploads, real species advice or external runtime services.

```sh
# Samples repository root
bundle exec rake
npm run build
```
