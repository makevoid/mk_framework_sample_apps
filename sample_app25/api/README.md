# Kinship — App 25 / idea 47

A family history evidence atlas for fictional research. Explore uncertain dates,
competing parent claims, original source transcripts, reviewed interpretations,
identity matches and preserved trees. This is shortlist application 2 of 20.

## Run

```sh
bundle install
bundle exec rake db:seed   # explicit migrations and idempotent fictional seed
bundle exec rake spec      # isolated in-memory database
```

## API

Writes accept typed, allowlisted JSON. Creates return raw records with HTTP 201;
updates return records with 200. Deletes return `{deleted: true}`.
`GET /resource` returns `{records, total}` with bounded `limit`/`offset` pagination;
`GET /resource/:id` returns `{record}`. Actions return `{record}` with 201.

| Route | Contract |
| --- | --- |
| `GET /atlas?tree_id=…` | Selected tree, original people, names, dates, sources/excerpts, claims, reviews, identity history, graph, stale states, fingerprint and frozen snapshots; empty workspace is valid |
| `POST /research_trees`, `PATCH/PUT /research_trees/:id` | Name and description |
| `POST /people`, `PATCH/PUT /people/:id` | Tree, displayed name, biography, illustrative portrait, earliest/latest birth and death years |
| `POST /events`, `PATCH/PUT /events/:id` | Tree, title, kind, place, notes, earliest/latest year |
| `POST /sources`, `PATCH/PUT /sources/:id` | Tree, title, archival reference, kind, notes and illustrative local plate |
| `POST /excerpts`, `PATCH/PUT /excerpts/:id` | Source, locator and transcription |
| `DELETE /research_trees/:id`, `/people/:id`, `/events/:id`, `/sources/:id` | Only unused records; dependent research is protected |
| Read-only resources | `names`, `participations`, `relationship_claims`, `claim_evidence`, `review_decisions`, `identity_merge_proposals`, `merge_events`, `tree_snapshots` |
| `POST /actions` | Domain actions below |

Existing editable records require their exact integer `version`. Stale writes
return 409. PATCH, PUT and framework legacy POST member update/delete routes are
supported. Records retain their owning tree; excerpts retain their source.

| `action` | Inputs and behavior |
| --- | --- |
| `add_name` | `person_id`, `text`, `kind`, `notes`; appends an original name |
| `participate` | `person_id`, `event_id`, `role`, `notes`; same-tree participation |
| `claim` | `tree_id`, `parent_id`, `child_id`, `argument`; creates an unresolved generic parent claim |
| `attach_evidence` | `claim_id`, `excerpt_id`, `stance` (`supports`/`contradicts`), `notes`; only unresolved claims, same tree |
| `review` | Claim `id`, `decision` (`accepted`/`rejected`), `reviewer`, `notes`, displayed evidence `fingerprint`; immutable review freezes the exact evidence |
| `propose_merge` | `tree_id`, `source_id`, `target_id`, `reason`; records current dependency versions of distinct unmerged identities |
| `merge` | Proposal `id`, `reviewer`, `notes`; checks unchanged identities and graph consistency; retains every original ID, name and reference |
| `undo_merge` | Merge-event `id`, `reason`; separates identities only when no later dependent research makes reversal unsafe |
| `snapshot` | `tree_id`, `title`, `notes`, displayed atlas `fingerprint`; immutable full record of research and identity history |

Acceptance needs at least one supporting excerpt and cannot introduce a direct,
indirect or merge-induced ancestry cycle. Contradicting excerpts remain visible.
Multiple competing claims may coexist; no biological parent limit or automatic
relationship inference is imposed. Dates use optional integer bounds from 1000
to 2100. Blank bounds stay unknown; equal bounds mean one year, not an invented
exact date. The possible parent-age range derives from the two recorded birth
ranges. A parent entirely younger than a child blocks acceptance.

Reviewed claims and evidence links are immutable. Source, excerpt and person
corrections make earlier reviews visibly stale while preserving their original
text. Accepted edges remain accepted interpretations until new research is
recorded; a new claim records reconsideration without rewriting the old decision.
Merge undo checks dependency versions across the entire joined identity group,
including later names, events, claims and linked source corrections. Independent
research on another identity does not block undo. Snapshots remain frozen even
after a safe undo. Reviewer names are attribution, not authentication.

## Interface and boundaries

A custom MkFrame component with separate Pug templates, an API resource and
Tailwind v4 build. The pale blue and ivory atlas uses portrait nodes, curved
relationship lines, archival transcript sheets, an uncertain-date timeline and
an identity comparison desk. The graph pans inside its own viewport on mobile;
all people and claims also have ordinary list controls. Deep links resolve their
owning tree; selection survives tab reload. Forms preserve rejected drafts,
contain keyboard focus and close with Escape.

One shared local workspace, fictional people and manually entered sources. No
accounts, DNA analysis, public people search, automated conclusions, external
runtime services or outbound messages. One small tree loads together; individual
history APIs paginate. Artwork is six registered local illustrations, not file
uploads or documentary evidence. Portrait keys: `elin-portrait`, `tomas-portrait`,
`mira-portrait`, `jonas-portrait`; source plates: `archive-table`, `river-village`.

## Verification

```sh
# Repository root
bundle exec rake
npm run build
```
