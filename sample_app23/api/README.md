# Matchday — App 23

The fourth complex application idea (idea 36): a local amateur football league and
four-team knockout tournament. Backend: published `mk_framework` **0.2.5**,
verified against RubyGems on 2026-09-13. Frontend: adjacent `sample_app23/ui`,
using MkFrame components, API resources, routing and compiled Pug.

## Run

From the collection root:

```sh
BUNDLE_GEMFILE=$PWD/sample_app23/Gemfile bundle exec rake -f sample_app23/Rakefile db:seed
bundle exec rake 'start_app[23]'
```

Open **http://127.0.0.1:5203/**; API **http://127.0.0.1:9423/**.
`db:seed` explicitly migrates and inserts the demo only into a completely empty
workspace. Start tasks never migrate or seed. `DATABASE_URL` selects another
SQLite database; tests always use isolated databases.

## The season

The demo contains eight fictional clubs, 32 players, four grounds, 28 league
fixtures, 24 confirmed results, one disputed score and three upcoming games.
Resolve the dispute from Match 25. Select lineups, kick off and submit/confirm
results for Matches 26–28. Record a manual tie decision if needed, then seed the
semifinals, start the knockout stage, and play through to the final.

A new competition automatically gets a league stage and a knockout stage. The
league office links to club entry, player registration and venue availability.
Generate deterministic single round-robin fixtures for 4–16 teams (odd counts
receive byes), inspect the drafts and publish only after resolving conflicts.
Matchweeks are seven days apart; shared venues get two-hour kickoff slots.
All dates and times are **UTC**, including the labelled datetime forms.

## Models, controllers and handlers

Fifteen models with independent migrations and explicit controller/handler files:
competitions, stages, teams, players, memberships, venues, availability windows,
fixtures, lineup entries, result submissions, disputes, result decisions, bracket
slots, competition reviews and activity events.

Controllers own data access through the catalog and operation modules. Every
multi-record write uses an immediate SQLite transaction and returns raw data,
avoiding duplicate framework lifecycle writes. Handlers only format raw values,
ISO dates and HTTP status. Models enforce field validation and database foreign
keys/uniqueness protect registrations and bracket slots.

| API | Contract |
| --- | --- |
| `GET /matchday?competition_id=1` | Competition overview, fixture summaries, derived standings, venues, rosters, bracket and recent activity |
| `GET /dossiers/:fixture_id` | Match sheet, eligible players, submissions, disputes and decisions |
| `GET /:resource` | `{records, total}` with bounded `limit`, `offset`, optional `competition_id`; named resources support literal `q` search |
| `GET /:resource/:id` | `{record}` |
| `POST /competitions`, `/stages`, `/teams`, `/players`, `/memberships`, `/venues`, `/availability_windows` | Create; raw record; 201 |
| `PATCH`, `PUT`, legacy `POST /:resource/:id` | Update these catalog resources with `version`; raw record; 200 |
| `DELETE /:resource/:id` | Delete unused catalog records with `version`; `{deleted: true}` |
| `POST /actions` | Typed operation body; `{record}`; 201 |

Writes require JSON. All updates and operations on existing records require the
current integer `version`; stale forms return 409 and keep their input in the UI.
Workflow records have read-only catalog endpoints; write them through actions.
Action names:

- `generate`, `publish`, `start_stage`: stage ID/version; generation also takes an ISO `starts_at` with timezone.
- `reschedule`: fixture ID/version, venue ID, `starts_at`, `ends_at`.
- `add_lineup`, `remove_lineup`: fixture ID/version and membership ID.
- `kickoff`: fixture ID/version.
- `submit_result`: fixture ID/version, integer home/away scores, `submitted_by`, optional shootout winner team ID.
- `confirm_result`: result submission ID/version, reviewer and decision reason.
- `dispute`: result submission ID/version and reason.
- `correct_result`: fixture ID/version, scores, reviewer, reason and optional shootout winner.
- `tie_break`: competition ID/version, all team IDs comma-separated in priority order, reviewer and reason.
- `advance`: competition ID/version, venue ID and next round's kickoff.
- `approve_review`, `reject_review`: review ID/version, reviewer and reason.

## Invariants and review

Scoring rules, team entry and stage format freeze once fixtures are generated.
Rosters lock when a stage starts; each team must have a player. Lineups accept only
registered players from the two participating clubs and lock at kickoff. This
small amateur demo requires at least one selected player per side, rather than
assuming every competition uses eleven-a-side squads.

Publication checks venue availability and interval overlaps for both teams and
grounds. Published fixture edits repeat those checks. Knockout games must follow
preceding-round fixtures. Standings derive only from confirmed league results,
using frozen win/draw points, then goal difference and goals scored. Remaining
ties require a recorded manual order before seeding; displayed tied rows use
stable ID order until that decision is recorded.

Unconfirmed/disputed results cannot advance. Correcting a score preserves its
original submission and decision history, recalculates the table, and voids
unstarted dependent knockout games before reseeding. Advancement is transactional
and cannot create a second final or duplicate slots.

If dependent play has started, a correction opens a competition review and
freezes further play without changing scores or participants. Explicit approval
voids affected games, preserves their history and allows a fresh bracket;
rejection retains existing games. Voided result history is read-only.

## Checks and scope

```sh
bundle exec rake
npm run build
```

This is a shared, unauthenticated local demo. All clubs, players, results and
venues are fictional. One league phase and one final-four single-elimination
stage, integer football scores, manually operated kickoff/result entry. No
registration fees, live feeds, payments or outbound team messages.
