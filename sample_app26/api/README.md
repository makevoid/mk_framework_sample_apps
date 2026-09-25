# Playtest — App 26 / idea 50

A tabletop game testing lab. Assemble immutable prototypes from exact rules and
card proofs, validate a scenario against the box contents, record manual play,
close complete sessions and compare results within their original versions.
Corrections append amendments while preserving original entries and closures.

## Run

```sh
bundle install
bundle exec rake db:seed   # explicit migrations and idempotent fictional seed
bundle exec rake spec      # private in-memory test database
```

## API

Typed, allowlisted JSON writes. Standard creates return a record with HTTP 201;
updates return a record with 200; deletes return `{deleted: true}`.
`GET /resource` returns `{records, total}` with bounded `limit`/`offset` pagination;
`GET /resource/:id` returns `{record}`. Domain actions return `{record}` with 201.

| Route | Contract |
| --- | --- |
| `GET /workbench?game_id=…` | Game, rule/component revisions, immutable prototypes, scenarios, questions, sessions, effective amended records and separated comparison groups |
| `POST /games`, `PATCH/PUT /games/:id` | Name, design description |
| `POST /component_definitions`, `PATCH/PUT /component_definitions/:id` | Game, component name, kind |
| `POST /scenarios`, `PATCH/PUT /scenarios/:id` | Game, title, description, seat count and total required component quantities |
| `POST /test_questions`, `PATCH/PUT /test_questions/:id` | Game, prompt, required boolean |
| `POST /ruleset_revisions` | Game, title, complete text, scoring label and integer score bounds; immutable after creation |
| `POST /component_revisions` | Component definition, title, rule text, illustrative local asset key; immutable after creation |
| `DELETE` on games, component definitions, scenarios, test questions | Only unused records; prototype, scenario and frozen-session dependencies are protected |
| Read-only resources | `prototype_manifests`, `sessions`, `seats`, `turn_events`, `score_entries`, `observations`, `session_amendments` |
| `POST /actions` | Explicit domain actions below |

Existing editable records require their exact integer `version`; stale updates
return 409. PATCH, PUT and framework legacy POST member update/delete routes are
supported. Records retain their original game. Rules and component proofs can be
revised only by creating a new immutable revision.

| `action` | Inputs and behavior |
| --- | --- |
| `freeze_prototype` | `game_id`, `ruleset_revision_id`, `title`, `components` JSON-array string; each item is `{revision_id, quantity}`; freezes full rules, definition names, proofs and counts |
| `start_session` | `prototype_id`, `scenario_id`, `scenario_version`, `title`, `names` JSON-array string; validates the total setup supply and exact seat count, freezes scenario and questions, creates all seats atomically |
| `turn` | Session `id`, `version`, `seat_id`, `move`, `notes`; appends the next numbered move |
| `score` | Session `id`, `version`, `seat_id`, integer `score`, `notes`; one original score per seat, checked against frozen bounds |
| `observe` | Session `id`, `version`, frozen `question_id`, `text`; one original answer per session question |
| `close` | Session `id`, `version`; requires at least one turn, all seat scores and all required frozen answers; seals the complete effective record |
| `amend` | Session `id`, `version`, `kind` (`score`/`observation`/`turn`), `record_id`, replacement `value` string, `author`, `reason`; appends a correction to this session's original score, answer or turn note |

A scenario's `requirements` is a JSON-array string of `{definition_id, quantity}`.
Quantities are total shared supply, not per-player allocations. Distinct component
IDs, integer quantities 1–200, 2–6 seats, at most 100 list entries. A prototype
contains only one proof per component definition, from the same game as its rules.
Every scenario requirement must fit the selected prototype before any session or
seat is written. Browser forms provide ordinary quantity and player-name controls;
JSON-array strings are a transport contract, not a user-facing editor.

Score ranges are ordered integers within -10000…10000. Scoring is manually
recorded; the app never executes rule text or infers gameplay. Every session write
requires the current version, preventing stale retries from duplicating turns or
closing twice. Original turns, scores, answers and closed snapshots are immutable.
Amendments are allowed before or after closure, use the original scoring bounds,
retain attribution/reason and change only the effective reading. Turn amendments
correct notes, not the original move or player. A closed session accepts only
amendments, not new play or answers. Author names provide attribution, not login.

Comparisons include closed sessions only. Each group uses one exact prototype and
one exact frozen scenario record; even compatible-looking rule versions are not
pooled. They disclose scoring instructions/unit, player count, setup version,
sample size, individual session totals, observed range and mean session total.
Totals use latest amended scores. Different groups have independent chart scales;
negative totals retain their signed label and bar length shows magnitude. No
statistical significance, win-rate inference or recommendation is claimed.

## Interface and boundaries

A custom MkFrame component, separate Pug views, typed API resource and Tailwind v4
build. The lavender/plum/honey studio has illustrated card racks, proof and rule
libraries, setup quantities, question sheets, a tabletop with named seats, turn
notebooks and version-specific score panels. The card rack scrolls within its
viewport on mobile. Forms retain rejected drafts, contain keyboard focus and close
with Escape. A session deep link resolves its owning game; game selection survives
tab reload.

The demo game **Afterglow**, its artwork, players and results are fictional. One
shared local workspace without accounts, automated gameplay, external runtime
services, printing/export production, payments or outbound messages. One small
game's research loads together; individual resource lists paginate. Local card
previews are registered illustrative assets, not file uploads.

## Verification

```sh
# Samples repository root
bundle exec rake
npm run build
```
