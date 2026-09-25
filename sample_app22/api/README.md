# Edition — Sample 22 (idea 40)

A local newsroom that connects pitches, manuscripts, factual claims, source
material, review findings, picture permissions, page placement and sealed issues.
Built with published `mk_framework 0.2.5`, SQLite and a paired MkFrame/Pug frontend.
There are **15 models, 45 controllers, 45 response-only handlers and 15 reversible
migrations**. Controllers use the local Catalog, Desk and Workflow modules for data
access; related operational writes and activity records share one transaction.

## Start

```sh
# From this backend directory:
bundle install
bundle exec rake db:migrate
# Optional, explicit illustrative data; only seeds a completely empty workspace:
bundle exec rake db:seed
# From the collection root:
bundle exec rake 'start_app[22]'
```

Open **http://127.0.0.1:5202/**. API: `http://127.0.0.1:9422`.
Collection path: `/sample_app22/ui/`. Starts never migrate or seed.
`DATABASE_URL`, `HOST`, `PORT`, `DB_POOL_SIZE` and `DB_POOL_TIMEOUT` are supported.
The app-level default Rake task starts Puma on port 3000; root `bundle exec rake`
runs the complete backend collection. Tests always use private in-memory databases,
ignoring `DATABASE_URL`.

This is an unauthenticated shared local workspace, with fictional reporting and
people. Reviewer names record attribution, not authenticated authorization.
There are no external runtime services, outbound messages or public distribution.
“Seal this issue” creates a local publication snapshot. Seeds preserve all existing
records and do nothing if any domain table contains data.

## A distinct newsroom interface

Compared the editor/show templates in Apps 10, 14 and 21 before building. Edition
owns its component, eight Pug view files and stylesheet; it does not subclass the
shared generic operations or workspace UI.

- **The desk:** a newspaper front page with a lead photograph and running order.
- **Story show:** a readable manuscript with reporting metadata in the left margin,
  claim annotations on the right and expandable earlier manuscripts below.
- **Writing:** a wide paper manuscript, large editable headline, standfirst, lined
  body and a separate editorial rail. Each save creates a new revision.
- **Review:** numbered claims, source excerpts and signed findings sit in adjoining
  columns. Picture clearance has its own photograph/caption/permission layout.
- **Pitch forms:** an editorial memo with To/From/Desk, working headline and angle.
- **Source show/forms:** an accession spine and transcript, plus a divided archive
  form with source-type choices and a full notes area.
- **Flatplan:** miniature pages contain the actual approved story. Empty pages
  have contextual placement controls. Publication reads as a frozen magazine issue.

Layouts adapt at 1100px, 760px and 480px. Forms retain input after rejected writes;
loading, error, empty and success states are implemented. The application uses
escaped text, accessible form labels, keyboard focus styles and local images.

## Data and API contract

| Resources | Access |
| --- | --- |
| `editions`, `sections`, `pitches`, `sources` | Index, show, create, update, delete, subject to history/state guards |
| `stories`, `revisions`, `claims`, `claim_sources`, `findings`, `media_assets`, `permissions`, `page_slots`, `snapshots`, `corrections`, `audit_events` | Read-only registers; writes use explicit workflow actions |

All records have `id`, `version`, `created_at` and `updated_at`. Foreign keys protect
linked evidence and history. Unique indexes protect issue numbers, section names,
commissioned pitches, revision numbers, source links, page positions, revision
placement, correction revisions and publication numbers.

- `GET /RESOURCE?limit=25&offset=0&q=TEXT` returns `{records: [...], total: N}`.
  Search runs before pagination across stored text and numeric IDs. Limit: 1–100.
- `GET /RESOURCE/:id` returns `{record: {...}}`.
- `POST /RESOURCE` returns the created raw record (201).
- `PATCH`, `PUT`, and retained legacy `POST /RESOURCE/:id` accept partial typed,
  allowlisted fields plus integer `version`, and return the updated raw record.
- `DELETE /RESOURCE/:id` and retained `POST /RESOURCE/:id/delete` return
  `{deleted: true}`. References and protected history reject deletion.
- `GET /desk?edition_id=ID` returns issues, sections, the selected issue's running
  order, flatplan, pitches, publication summaries and recent activity.
- `GET /dossiers/:story_id` returns the latest manuscript, previous revisions,
  claims with sources and review histories, images with permissions, blockers and
  any pending correction.
- `POST /actions` accepts an `action` and its inputs, returning
  `{record: {...}, message: "Saved to the newsroom record."}` (200).

Use `Content-Type: application/json` for writes, including DELETE with `{}`.
Malformed types return 400, missing records 404, unsupported methods on read-only
resources 405, stale versions/state/reference conflicts 409, and model validation
errors 422. Body text is bounded to 50,000 characters; other input strings to 5,000.

| Action | Inputs besides `action` | Result |
| --- | --- | --- |
| `commission` | pitch `id`, `version`, optional `body` | Create one story and its first manuscript; lock the pitch |
| `revise` | revision `id`, `version`, optional `title`, `standfirst`, `body` | New current manuscript with copied claims, sources and image references; fresh reviews required |
| `add_claim` | `revision_id`, revision `version`, `text` | Add a mandatory factual claim to a draft |
| `edit_claim` | claim `id`, `version`, `text` | Change wording; previous finding becomes stale |
| `link_source` / `unlink_source` | claim `id`, `version`, `source_id` | Change evidence links; previous finding becomes stale |
| `review_claim` | claim `id`, `version`, `evidence`, `result`, `reviewer`, `notes` | Append verified/rejected finding against exact displayed evidence |
| `add_media` | `revision_id`, revision `version`, `name`, `asset_key`, `credit` | Attach a local picture reference to a draft |
| `record_permission` | media `id`, `version`, `decision`, `reviewer`, `notes` | Append cleared/denied permission decision |
| `approve` | revision `id`, `version` | Approve only after mandatory claims and images pass |
| `assign_page` | `edition_id`, issue `version`, `revision_id`, `page_number` | Place a current approved story from the same issue |
| `clear_page` | page-slot `id`, issue `version` | Remove an assignment from an issue in planning |
| `publish` | issue `id`, `version` | Validate every page and freeze one complete issue snapshot |
| `begin_correction` | snapshot `id`, `story_id`, current revision `version`, `reason`, optional manuscript fields | Open a new revision linked to the original publication |
| `publish_correction` | correction `id`, issue `version` | Replace that story in a new snapshot after renewed review |

`evidence` is a JSON string containing `[{"id":SOURCE_ID,"version":VERSION}, ...]`,
ordered by source ID. It must match the versions displayed when reviewing. A source
edit during an open review rejects submission rather than attributing a finding to
unseen evidence. The UI supplies this value automatically.

## Workflow guarantees and boundaries

Claims need at least one attached source before review; every manuscript needs at
least one mandatory verified claim before approval. Findings are valid only for the
claim version and linked source versions they examined. Source edits make affected
findings stale, including on approved manuscripts. New revisions conservatively
require fresh claim reviews and image permission decisions. Earlier manuscript text
and finding histories remain available. Pending correction manuscripts can also be
revised before final approval.

Page placement requires current approval, current evidence and cleared images.
One revision can occupy one page in its issue. Publication rechecks all of these
conditions under `BEGIN IMMEDIATE`, including whether a newer manuscript exists.
A failed operation leaves all related writes and activity records unchanged.
Repeated commissioning, revision saves with an old version, initial publication
and correction publication cannot duplicate their effects. Review and permission
decisions are intentionally append-only events and may be recorded again.

A snapshot stores complete manuscript text, claims, source excerpts, findings,
image references, permissions and page assignments. Later source or catalog edits
cannot rewrite it. Correction publication starts from the newest issue snapshot
and replaces the corrected story only, preserving other previously published
corrections. One pending correction per story is enforced within the transaction.

The demo supports 1–24 fixed page slots, one story per page, plain-text manuscripts
and three local illustrative photographs. Sources are manually entered documents,
interview excerpts or observation notes. It does not upload arbitrary files, generate
print-ready layouts, automatically fact-check, send notices or publish externally.
The issue selector contains the newest 100 issues; the source picker searches the
full archive and returns the first 25 matches. Narrow its search to find additional
records. Register APIs remain paginated. A selected issue's stories and dossiers
are loaded together, so this is intended for small editorial workspaces.

## Verification and assets

Three original local photographs and adjacent metadata live in
`../ui/assets`: `harbor-report.webp` (**xhigh**),
`printing-room.webp` (**high**) and `night-garden.webp` (**high**).
All are 1536×1024, generated through the shared Ruby/fal tool using exactly
`openai/gpt-image-2.5/sunburst/text-to-image`. The shared manifest preserves prompts;
adjacent JSON preserves request IDs, settings and dimensions. Generated artwork is
illustrative, and source/reporting fixtures are fictional.
