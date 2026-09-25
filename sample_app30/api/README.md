# Hexworld — fictional atlas and alternate histories

App 30 implements shortlist idea 59 using published `mk_framework` **0.2.5**.
Twelve models with reversible migrations cover axial hex maps, places, factions,
connected territories, directed rivers, historical events and immutable eras.
The [paired frontend](../ui/README.md) is a parchment atlas with
fourteen local Sunburst xhigh illustrations.

## Run and check

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed       # explicit, optional fictional demo; idempotent
bundle exec rake spec         # 38 isolated HTTP examples
```

From the collection root, `bundle exec rake` runs every API request suite; `npm run build` from the repository root validates the UI collection.
Start with `bundle exec rake 'start_app[30]'`: frontend **http://127.0.0.1:5210/**,
API **http://127.0.0.1:9430/**. Start tasks do not migrate or seed. Direct backend:
`bundle exec rake dev`, optionally setting `HOST` / `PORT`. `DATABASE_URL` defaults
to `sample_app30.db` beside `database.rb`; connection options are `DB_POOL_SIZE`
and `DB_POOL_TIMEOUT`. Tests use private in-memory SQLite. Datetimes use UTC.

## Records and HTTP contract

| Resource | Fields and purpose |
| --- | --- |
| `worlds` | `name`, `description`, `width`, `height`; creation atomically creates all cells in a 2–8 × 2–8 axial grid; dimensions then fixed |
| `hex_cells` | Immutable `world_id`, `q`, `r` coordinates, unique within the world |
| `factions` | `world_id`, `name`, `description`, `color` (`coral`, `teal`, `gold`, `violet`), `crest` (`sun`, `heron`, `moon`, `oak`); stable, create-only identities |
| `atlas_drafts` | `world_id`, `title`, `year` (0–9999); status starts `draft`; optional `base_snapshot_id` comes only from branching |
| `terrain_revisions` | Append-only `draft_id`, `cell_id`, `terrain`, boolean `outlet`; use paint action |
| `settlements` | `draft_id`, `cell_id`, `name`, `kind` (`village`, `citadel`, `harbor`), `description`; one settlement per cell/draft |
| `road_segments` | `draft_id`, `from_cell_id`, `to_cell_id`, `name`; unique undirected edge |
| `river_segments` | `draft_id`, `from_cell_id`, `to_cell_id`, `name`; unique outgoing segment per source cell |
| `territory_drafts` | `draft_id`, `faction_id`, `cells` (JSON-array string), boolean `allow_enclaves`; one territory per faction/draft |
| `historical_events` | `draft_id`, `year`, `title`, `description`, `cells` (JSON-array string, may be empty) |
| `change_proposals` | `draft_id`, `title`, `description`, `kind` (`terrain`/`territory`), `subject_id`, `value` (JSON-object string), `event_title`; starts `pending` |
| `era_snapshots` | Immutable `world_id`, `draft_id`, nullable `parent_id`, `year`, `title`, frozen JSON `manifest`, SHA-256 `fingerprint` |

Every resource supports `GET /resource` (`{records, total}`, `limit`/`offset`) and
`GET /resource/:id` (`{record}`). Worlds, drafts, settlements, roads, rivers,
territories and events support POST create, PATCH/PUT member update and DELETE
member delete. Factions and proposals are create-only through ordinary CRUD;
hex cells, terrain revisions and snapshots expose no direct writes. Legacy POST
member update and delete routes remain available.

Creates return a raw record with 201; updates a raw record with 200; deletes
`{deleted: true}`. Updates/deletes require integer `version`. Parent relationships
stay fixed after creation. Typed request fields use JSON numbers and booleans,
not numeric strings. Cell lists contain distinct positive integer IDs, up to 64.
Unknown fields are ignored; text is bounded to 20,000 characters. Invalid types
and bounds return 400; missing references 404; stale versions, invalid geography
and protected dependencies 409; missing model-required fields 422. Actions return
`{record}` with 201. Domain operations own immediate transactions and return raw
results; handlers only serialize, avoiding duplicate framework persistence.

`GET /atlas?world_id=1&draft_id=2` returns worlds, selected world/draft, drafts,
cells, factions, snapshots, current map, validation review, ancestor snapshots and
comparable published alternatives. Defaults select the first world and latest
draft. A published map reads its frozen manifest. The app is a local shared
fictional workspace: no accounts, GIS, notifications or real-world navigation.

## Geographic rules

Axial neighbors differ by `(1,0)`, `(-1,0)`, `(0,1)`, `(0,-1)`, `(1,-1)` or
`(-1,1)`. The same cell IDs remain aligned across every era of one world.
Terrain is `grassland`, `forest`, `mountain`, `desert`, `water` or `marsh`; the
latest revision per cell defines the working map. An outlet must be water.

Settlements and road endpoints require land (any terrain except water). Roads
join adjacent cells; reversed endpoints are canonicalized to the same edge.
Territories use same-world land cells without overlap. A territory must connect
through axial edges unless its explicit enclave exception is true. Terrain
painting may invalidate existing geography; publication checks the entire map
again and explains repairs. It does not silently relocate places or borders.

Rivers join adjacent cells and point downstream. Tributaries can merge; a source
cannot split into two outgoing segments. Cycles and outgoing edges from configured
outlets are rejected. Publication requires every river's terminal destination to
be a configured water outlet. These are fictional map consistency rules, with no
physical hydrology, elevation solver or procedural terrain generation.

## Atomic actions and preserved history

All actions use `POST /actions` with an `action` field:

| Action | Additional input | Result |
| --- | --- | --- |
| `paint` | `id` = draft, `version` = draft version, `cell_id`, `terrain`, optional boolean `outlet` | Append terrain revision and advance draft version |
| `publish` | `id` = draft, `version`, `title` | Validate and freeze the complete map; mark draft published |
| `branch` | `id` = snapshot, `title`, `year` strictly later than parent | Copy preserved geography into a new editable draft |
| `apply` / `reject` | `id` = proposal, its `version`, current `draft_version` | Resolve a pending proposal and advance versions atomically |

Publishing requires valid places, roads, territories, terminal river outlets,
event dates, at least one historical event and no pending proposals. A branch's
events must occur after its parent year and no later than its draft year. Changing
the draft year is checked again at publication. Map edits advance the draft version
so publication cannot silently use an out-of-date review.

The snapshot preserves world/cell geometry, latest terrain, faction identities,
settlements, roads, rivers, territories, events and resolved proposals. Subsequent
map writes are locked. Branching copies that exact terrain and geography with new
record IDs but original cell/faction IDs; it starts with no new events or proposals.
Parent manifests and fingerprints remain unchanged. Two published alternatives
with the same parent can be compared by aligned cell ownership and terrain.

A terrain proposal uses the cell as `subject_id` and `value` such as
`{"terrain":"forest","outlet":false}`. A territory proposal uses the faction as
`subject_id` and `{"cells":[2,3,8,9],"allow_enclaves":false}`. Values are JSON
strings in the request. Applying validates the replacement and writes it together
with the named historical event in one transaction. A failed proposal remains
pending without partial geography, event or version changes. Rejection records
no event. Proposals cannot be edited or applied twice.

Unused drafts may be deleted once their geography, events and proposals are gone;
terrain revision cleanup is automatic. Published or ancestral drafts are protected.
An unused world can be deleted after all drafts and factions are absent; its cells
are removed atomically. Faction identities are permanent.

## Demo and verification

Explicit seed creates The Lumen Marches (6×4), three factions, three settlements,
an amber road and a Silverthread river ending at a configured lake outlet. Year 80
is preserved; Year 100 is an editable branch awaiting its new story. Nothing is
migrated or seeded by server startup.
