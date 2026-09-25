# Nightjar — a wildlife observation atlas

App 32 implements shortlist idea 71 (9/20). A local field group records repeat
surveys and casual observations, preserves uncertain identifications, links
confirmed duplicate reports and compares immutable seasonal summaries alongside
survey effort. The paired frontend is [Nightjar UI](../ui/README.md).
All demo sites, visits and observations are fictional. Generated artwork is
illustrative, not evidence of real sightings. There is no automatic species
recognition, population estimate, public location service or outbound messaging.

Uses published `mk_framework` **0.2.5**, verified against the RubyGems version API.
Fourteen models and reversible migrations; 52 individual controllers and 52
response-only handlers, plus the binary photo route. SQLite foreign keys protect
referenced sources. Boot never creates tables or seeds data. Domain operations
own explicit transactions and return raw data; handlers only format responses.

## Run and verify

From this directory, explicitly run `bundle exec rake db:seed` for the idempotent
demo. From the repository root, `bundle exec rake 'start_app[32]'` starts the UI
at **http://127.0.0.1:5212/** and API on **9432**. Start tasks do not migrate or seed.
Use `bundle exec rspec` here for the 50 direct HTTP examples. Root
`bundle exec rake` runs every backend, including standalone production rollback,
empty boot, repeat migration, explicit/idempotent seed and foreign-key checks.
Tests use isolated databases. Do not run the default app rake task as a test task;
it starts the development server.

## Data and constraints

| Resource | Meaning and principal constraints |
| --- | --- |
| `projects` | Field group name, description and monotonic version. Relevant child changes advance the project version. |
| `sites` | Project-owned name, habitat (`marsh`, `woodland`, `meadow`, `lakeside`), fictional local x/y positions 5–95, description, version. |
| `route_definitions` | Name and ordered `site_ids` JSON string containing 2–12 distinct same-project sites, description, version. |
| `survey_protocols` | Permanent name, `survey_method` (`fixed`/`route`), `target_group` (`birds`/`mammals`/`all`) and instructions. Create-only identity. |
| `visits` | Project, title, survey/casual kind, date, explicit season label, start/end minutes, exactly one site or route, optional protocol, notes, version and frozen location manifest. |
| `effort_records` | One per visit: active minutes, 1–20 observers, route distance, actual covered sites, weather, notes and version. Editable corrections. |
| `encounters` | Visit, preserved site, title, within-visit time, nullable count, source note and version. |
| `taxon_labels` | Project-owned common name, optional Latin name, birds/mammals group, one of six reference illustrations and notes. Create-only. |
| `identification_proposals` | Encounter, same-project taxon, possible/likely confidence and rationale. Append-only. |
| `review_decisions` | Encounter, accept/unresolved outcome, optional candidate, reviewer, reasoning and reviewed evidence fingerprint. Append-only action history. |
| `duplicate_groups` | Visit, canonical encounter, reason, active/reversed status and version. Created and reversed through actions. |
| `duplicate_members` | Retained group-to-encounter membership. Each active group has 2–20 reports from the same visit. |
| `photos` | Encounter, caption, generated/upload source, asset key or local binary, media type and version. Append-only. JSON never exposes binary data. |
| `summary_snapshots` | Project, exact protocol, year, season, title, frozen JSON manifest and SHA-256 fingerprint. Immutable. |

Dates use valid `YYYY-MM-DD` values from 2000–2100. Seasons are explicit authored
labels (`spring`, `summer`, `autumn`, `winter`); no hemisphere or climate inference
is made. Visit times are whole minutes within one calendar day, start 0–1439 and
end 1–1440, with end after start and a maximum interval of 720 minutes. Split
longer or overnight visits. Encounter times include the start and exclude the end.
A time correction must still contain all encounters and recorded active effort.

Survey visits require a protocol whose method matches their site/route choice.
Casual visits have no protocol and stay out of standardized summaries. Visit
parents, kind and location scope are fixed after creation. The creation-time
location manifest preserves site names, positions and route order despite later
site/route edits. Referenced routes and sites cannot be removed.

Effort requires 1–elapsed active minutes and 0–100,000 whole meters; fixed-point
visits use zero distance. `covered_sites` is a JSON string with 1–12 distinct IDs
from the visit's frozen locations. Fixed-site creation defaults it to that site;
route visits must explicitly name coverage. Coverage corrections must retain
existing encounter sites, and new encounters must be within recorded coverage.
Summaries never assume an entire walking route was surveyed.

An encounter count is `null` for unrecorded, or a whole number 0–100,000. Null is
never converted to zero. Proposals must match the protocol's target group unless
it allows all; casual visits may use any same-project label. Reference artwork
keys are `nightjar`, `tawny-owl`, `barn-owl`, `reed-warbler`, `fox`, `deer`.

## HTTP contract

Writes use JSON objects and `Content-Type: application/json`. Typed allowlists
reject malformed values. Text fields are bounded at 20,000 characters. Request
bodies are bounded at 8 MB. All responses use `cache-control: no-store`.

| Method and path | Response / behavior |
| --- | --- |
| `GET /RESOURCE?limit=…&offset=…` | `{records, total}` with framework pagination. |
| `GET /RESOURCE/:id` | `{record}`; photo metadata excludes binary data. |
| `POST /RESOURCE` | Created raw record, 201, for writable resources below. |
| `PATCH` or `PUT /RESOURCE/:id` | Updated raw record, 200; requires current `version`. |
| `DELETE /RESOURCE/:id` | `{deleted: true}`, 200; requires current version and no protected references. |
| Legacy `POST /RESOURCE/:id`, `POST /RESOURCE/:id/delete` | Retained update/delete compatibility where supported. |
| `POST /photos` | `{encounter_id, caption, data}` where `data` is an image data URL; returns metadata, 201. |
| `GET /photo_files/:id` | Uploaded bytes with declared image type and `x-content-type-options: nosniff`. Generated demo references return 404. |
| `GET /field_atlas` | Complete selected workspace described below. |
| `POST /actions` | Domain action result `{record}`, 201. |

Full CRUD applies to projects, sites, routes, visits, effort and encounters.
Protocols, taxon labels and proposals allow create and reads. Photos allow uploads
and reads. Reviews, duplicate groups/members and snapshots are read-only resources
whose writes occur through actions. There are no generic mutation endpoints for
immutable history. Errors use `{error, …}` with 400 malformed input, 404 missing
record, 409 stale/conflicting scope or protected references, and 422 model
validation errors. Failed multi-record changes roll back atomically.

`GET /field_atlas` accepts nonnegative integer `project_id`, `visit_id`,
`encounter_id`, `snapshot_id`, `compare_id`. Zero or omission selects defaults
(first project/visit/encounter); no snapshot is selected unless specified. Returns
projects, project, sites, routes, protocols, taxa, visits, visit, encounter,
`visit_data`, `detail`, snapshots, snapshot and comparison. `visit_data` includes
frozen locations, effort, source encounters with identification state, duplicate
groups/members and excluded source IDs. Empty workspaces return
`{projects: [], project: null}`. Selected children must belong to the selected
visit/project. A comparison requires the same project and exact protocol identity.

## Decisions, duplicate reports and evidence

`POST /actions` accepts:

- `action: "decide"`: encounter `id`, encounter `version`, current
  `project_version`, `evidence_fingerprint`, `outcome`, `proposal_id` when accepting,
  `reviewer`, `rationale`. A candidate must belong to this encounter. Unresolved
  decisions use a null candidate. Earlier candidates and decisions remain intact.
- `action: "combine"`: visit `id` and `version`, current `project_version`,
  `members` JSON ID string, `canonical_encounter_id`, `reason`. Sources must be
  distinct and from this visit; canonical must be a member. Sources cannot belong
  to another active group. Group, members and version changes commit together.
- `action: "reverse"`: duplicate-group `id` and current `version`. Only active
  groups can reverse. Membership and reason remain preserved; future summaries
  count the separate reports again.
- `action: "summarize"`: project `id` and `version`, same-project `protocol_id`,
  `year`, `season`, `title`. Preserves a complete immutable manifest.

The evidence fingerprint includes the encounter source record, visit date/times,
visit notes, frozen location manifest and all photo metadata. The latest review
only provides an accepted identification while this fingerprint still matches.
Adding a photo or correcting the encounter makes the prior decision stale;
re-review is explicit. Adding another candidate does not invalidate evidence.
Effort corrections do not invalidate an otherwise unchanged identification.
Project versions guard concurrent reviews and duplicate decisions as well as
summary creation. No review overwrites a candidate or source photograph.

Duplicate handling is an explicit judgment, never automatic matching. The chosen
canonical record supplies the count and identification. Other member reports do
not contribute a second time, but every source, candidate, review and photo remains
available. Differing counts are not silently added. Reversal affects future
summaries; already preserved records retain their original grouping.

Uploads accept strict base64 PNG/JPEG/WebP data URLs, 12–5,000,000 decoded bytes,
with matching format signatures. Bytes are stored locally in SQLite and served
through the binary endpoint. Validation is a signature check, not image-content
recognition. There is no external URL fetch or automatic identification. Caption
and source history are retained; photos have no update/delete route.

## Saved summaries and comparisons

A summary includes only standardized visits matching the exact protocol, year
and season, with at least one matching visit and recorded effort for every visit.
Limits: 250 matching visits, 500 encounters per visit. Each source contains its
visit, effort, all encounter records, identification state, proposals, reviews,
photo metadata, duplicate groups and contribution flags. The manifest also freezes
project/protocol/taxon labels and its SHA-256 fingerprint.

Summary fields include visit count, active minutes, observer-minutes
(`active_minutes × observers`), recorded route meters, actual site coverage,
source reports, excluded duplicate reports and unresolved records. Taxon and site
rows report source-record counts, known/unknown/explicit-zero count records and
known individuals. `individuals` is **null when no count is known**, including an
empty set, otherwise the sum of known counts; unknown records remain visible
alongside the known sum. Unresolved or stale identifications are grouped separately.

Comparisons require the same project and exact protocol ID; seasons and years may
differ. Both saved manifests are returned, showing effort before counts. These
are observation records, not normalized abundance estimates or proof of absence.
Corrected effort, new evidence or reversed duplicates require a new snapshot and
do not rewrite earlier manifests.

## Fictional demonstration

Marshlight has six sites, a fixed bird protocol, a separate walking protocol,
five visits, nine encounters/photos and two preserved seasonal summaries. The
first spring encounter has nightjar and tawny-owl candidates. Accepting nightjar
raises its spring known count from 3 to 5. Linking sources 1 and 2 with source 2
canonical returns it to 3, retaining both notes and photos. Spring effort starts
at 75 active / 105 observer-minutes; correcting the first visit from 30 to 40
minutes yields 85 active / 125 observer-minutes in a new summary. The summer
warbler label has an unrecorded count that stays unknown. A partial walking route
and a casual evening sighting remain separate from fixed-protocol summaries.
