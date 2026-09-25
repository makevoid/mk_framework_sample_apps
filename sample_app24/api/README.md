# Digsite — App 24 / idea 45

A local archaeological field notebook for a fictional excavation. Draw trenches,
record versioned context observations, connect layers in an acyclic stratigraphic
matrix, review possible equivalences, preserve find provenance, and compare
interpretations against their frozen evidence.

## Run

```sh
bundle install
bundle exec rake db:seed     # explicit migrations and idempotent fictional seed
bundle exec rake spec        # private in-memory databases
```

From the repository root, `bundle exec rake 'start_app[24]'` starts the frontend
at **http://127.0.0.1:5204/** and API on **9424**. Startup never migrates or seeds.
`DATABASE_URL` overrides the default `sample_app24.db`. The root
`bundle exec rake` runs every API request suite.

Generated from the published **mk_framework 0.2.5** CLI. Twelve models and
reversible migrations, 34 controllers and 34 response-only handlers. Catalog,
Geometry, FieldRecord and Workflow belong to the controller layer. Operational
writes use a single immediate transaction and return raw hashes, avoiding a
second framework persistence write. No tables or seed records are created at boot.

## API

JSON is required for every write. Standard creates return the record with HTTP
201, updates return the record with 200, and deletes return `{deleted: true}`.
`GET /resource` returns `{records, total}` with bounded `limit`/`offset` pagination;
`GET /resource/:id` returns `{record}`. Actions return `{record}` with 201.

| Endpoint | Contract |
| --- | --- |
| `GET /workspace?site_id=…` | Selected site's complete field record, grouped graph, revisions, interpretations, reviews, snapshots and evidence fingerprint; empty workspace is valid |
| `POST /sites`, `PATCH/PUT /sites/:id`, `DELETE /sites/:id` | Name and description; only empty sites can be deleted |
| `POST /trenches`, `PATCH/PUT /trenches/:id`, `DELETE /trenches/:id` | Site, name, x/y origin, width/height; only empty trenches can be deleted |
| `POST /contexts`, `PATCH/PUT /contexts/:id` | Trench, name, kind, description, dating; updates also require a reason and append a context revision |
| `POST /actions` | Explicit domain actions below |
| Read-only resources | `context_revisions`, `links`, `equivalence_proposals`, `finds`, `find_locations`, `photographs`, `interpretations`, `review_decisions`, `archive_snapshots` |

All existing site/trench/context writes and find relocations require the exact
integer `version` shown to the user. Stale changes return 409. PATCH/PUT updates
and the framework's legacy POST member update/delete routes remain available.
Read-only history has no public mutation route.

`POST /actions` accepts:

| `action` | Required values and behavior |
| --- | --- |
| `link` | `site_id`, `upper_id`, `lower_id`, `notes`; accepted above/below observation, rejected if cyclic after equivalence grouping |
| `propose_equivalence` | `site_id`, `left_id`, `right_id`, `reason`; creates a pending proposal |
| `review_equivalence` | `id`, `decision` (`accepted`/`rejected`), `reviewer`, `notes`; one immutable review; invalid merges leave proposal pending |
| `record_find` | `site_id`, `context_id`, `name`, `material`, `description`, `asset_key`, `x`, `y`, `depth`, `reason`; creates object and initial location atomically |
| `relocate_find` | `id`, `version`, `context_id`, `x`, `y`, `depth`, `reason`; appends provenance without erasing the original location |
| `attach_photo` | `context_id`, `asset_key`, `caption`, `credit`; appends a local illustrative photographic plate |
| `interpret` | `site_id`, `title`, `narrative`, displayed `fingerprint`, optional `parent_id`; freezes the current field evidence as a new reading |
| `review_interpretation` | `id`, `decision`, `reviewer`, `notes`; acceptance requires unchanged evidence |
| `archive` | `id`; requires accepted review and unchanged evidence, creates an immutable snapshot of evidence, argument, graph and review |

Trenches lie in a **100 × 70 m** local grid, with dimensions at least 1 m.
Coordinates increase east and south from the northwest origin. Finds must lie
inside their context's trench, with a 0–100 m depth below datum. Resizing must
retain all historic find locations. Contexts keep their original trench; links,
equivalences and find corrections cannot cross sites.

Equivalences are grouped before topological ordering, including transitive
groups. Any direct or indirect cycle returns 409 without a partial write.
Independent matrix columns have no asserted relative order. Reviews record
attribution, not authentication. New evidence makes an old reading stale; a new
reading can cite its predecessor. Existing interpretations and archives never
change. The snapshot includes every context version, find location event,
photographic reference, accepted link/equivalence and review at sealing time.

## Interface and boundaries

MkFrame components, separate Pug templates, a typed API resource and Tailwind v4
build support. The trench map has two-corner drawing and equivalent numeric
entry. A scrollable matrix keeps independent horizons readable on mobile. The
find cabinet supports search, initial accession, correction and expandable
provenance. Interpretation selectors compare different readings and evidence
versions. Field-entry dialogs retain rejected values and support keyboard focus
containment and Escape. The selected site survives reload within the browser tab.

This is one shared local workspace without accounts, GIS, laboratory dating,
external runtime services, outbound publication or automated historical claims.
The workspace loads one site's complete record for this small demonstration;
individual history endpoints are paginated. Photographs are attachments from
**five local generated demo plates**, not file uploads. `asset_key` must be one
of `excavation-aerial`, `section-wall`, `ceramic-fragment`, `bronze-pin`, or
`field-lab`. The illustrative aerial is a backdrop, not an orthorectified survey.

## Verification

```sh
# Repository root
bundle exec rake
npm run build
```
