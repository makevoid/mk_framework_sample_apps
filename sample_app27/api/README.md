# Common Ground — App 27 / idea 52

A fictional participatory-budget simulation: prepare proposals and estimates,
freeze eligibility and tie priorities, collect one approval ballot per local
participant account, and explain every step of a reproducible allocation.
Corrections append counting decisions and superseding publications without
changing original ballots or earlier results.

## Run

```sh
bundle install
bundle exec rake db:seed  # explicit migrations and idempotent fictional seed
bundle exec rake spec    # isolated in-memory test database
```

From the samples root, `bundle exec rake 'start_app[27]'` starts
**http://127.0.0.1:5207/** with API **9427**. Start tasks never migrate or seed.
`DATABASE_URL` overrides `sample_app27.db`. Published **mk_framework 0.2.5**;
14 models/reversible migrations, 30 controllers and 30 response-only handlers.
Controller-layer domain operations use immediate transactions and return raw
records to avoid duplicate framework persistence.

Fictional local accounts (also available through the sign-in form):

| Role | Email | Password |
| --- | --- | --- |
| Participant | `neighbor@commonground.test` | `neighbor275208` |
| Facilitator | `facilitator@commonground.test` | `commons275208` |

Registration creates participants only. Passwords use salted PBKDF2; session
cookies are HttpOnly, SameSite Strict, expire after eight hours and are Secure
under HTTPS. Stored tokens are hashed. Login attempts are rate-limited.
The seeded round has five proposals, a €100,000 budget and four submitted ballots;
the primary demo participant has not voted. A second round is an empty draft.

## API and invariants

JSON lists use `{records, total}` with bounded `limit`/`offset`; individual reads
use `{record}`. Standard creates/updates return a raw record, actions return
`{record}`, deletes return `{deleted: true}`. Typed allowlists reject invalid
input. Existing editable records require their integer `version`; conflicts are
409. PATCH/PUT and framework legacy POST member update/delete routes work.

| Route | Contract |
| --- | --- |
| `GET /board?round_id=…` | Role-filtered round workspace, proposals, histories, frozen rules, permitted counts/results and this participant's own ballot |
| `POST /accounts` | Name, email, password; register a participant and establish a session |
| `GET/POST /sessions`, `DELETE /sessions/current` | Current session, sign in, sign out |
| `POST /rounds`, `PATCH/PUT /rounds/:id` | Facilitator: name, description, integer `budget_cents`; draft only |
| `POST /project_proposals`, `PATCH/PUT /project_proposals/:id` | Facilitator: round, title, category, description and local `asset_key`; draft only |
| `DELETE` rounds/project proposals | Facilitator: unused draft records only; dependent history protected |
| `POST /cost_revisions` | Facilitator: `project_id`, integer `amount_cents`, `notes`; immutable, draft only |
| `POST /eligibility_decisions` | Facilitator: project, `eligible`/`ineligible`, reason; immutable, draft only |
| Read-only resources | `rule_snapshots`, `count_runs`, `allocation_entries`, `result_snapshots`, plus proposal/cost/eligibility reads |
| `POST /actions` | Explicit workflow below |

| `action` | Required inputs and behavior |
| --- | --- |
| `open` | Facilitator: round `id`, `version`, `tie_order` JSON-array string containing all eligible project IDs exactly once; freezes complete rules, proposal descriptions, estimates and eligibility |
| `save_draft` | Participant: round `id`, draft `version` (0 for new), `choices` JSON-array string of distinct eligible IDs; account identity comes from the session |
| `submit` | Participant: round `id`, saved draft `version`; atomically preserves one ballot and its choices; empty approval ballots are valid |
| `close` | Facilitator: round `id`, `version`; rejects all later ballot/draft writes |
| `count` | Facilitator: closed/published round `id`, `version`; preserves exact inputs, fingerprint and every allocation step |
| `review_ballot` | Facilitator: closed/published round `id`, `version`, `ballot_id`, `decision` included/excluded, `reason`; appends a counting correction |
| `publish` | Facilitator: round `id`, `version`, `count_id`, `title`, `reason`; count must match current input fingerprint; appends an immutable result, superseding the previous result if present |

Budgets and costs are integer euro cents from 1 through 100,000,000. The UI parses
ordinary euro decimals into cents without fractional arithmetic. Opening requires
an eligibility decision for every proposal, an estimate for each eligible idea,
and 1–24 eligible projects. Project, cost, eligibility, budget and tie-order edits
are forbidden after opening. Ballot choices have at most 24 distinct IDs; combined
approved costs may exceed the budget because approval is not personal spending.

The frozen algorithm ranks approval counts descending, resolves ties with the
predeclared complete priority, then funds each project if its cost fits the
remaining budget. A skipped project consumes nothing, so a later smaller idea
can fit. **Zero-approval projects remain eligible.** This is a simple documented
rule, not an optimal-packing solver. Identical inputs reproduce the fingerprint
and allocation. Repeated counts are independently inspectable records.

Ballot corrections never edit choices. Publication rejects a stale count after
any counting-status correction. The result snapshot includes rules, allocations,
counts and a fingerprint, without participant identities or individual ballots.
The public cannot inspect draft rounds, unpublished counts or others' ballots.
Facilitators can inspect original counting inputs through the API; the desk shows
ballot IDs and correction history. This is not a secret-ballot system or civic
identity verification. Local account registration does not prevent a person from
creating multiple accounts. No real election, funding transfer or outbound message.

## Frontend and artwork

Custom MkFrame component/API resource, separate Pug views, Tailwind v4 build and
responsive blue/ivory/lime design. Architectural proposal models lead into approval
sheets, a facilitator register, an illustrated allocation ledger with exact budget
arithmetic, and immutable result history. Round/count selectors are controlled;
project deep links resolve the owning round. Unsaved approval choices survive
in-app navigation; saved drafts survive reload. Forms preserve rejected input,
contain keyboard focus and close with Escape.

## Verification

```sh
# Samples root
bundle exec rake
npm run build
```
