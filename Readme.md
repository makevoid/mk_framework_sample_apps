<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/readme-banner-dark-1280x320.png">
    <img src=".github/assets/readme-banner-light-1280x320.png" alt="MK Framework sample apps" width="100%">
  </picture>
</p>
<p align="center"><b>Fork one. Point your AI at it. Make it yours.</b></p>

<p align="center">
  <a href="https://youtu.be/id_GWsE0qDQ"><img src=".github/assets/youtube-video.png" alt="Watch the video: 33 apps, fork one, let AI evolve it" width="720"></a>
  <br>
  <a href="https://youtu.be/id_GWsE0qDQ">▶ Watch the video on YouTube</a>
</p>

# MK Framework sample applications

Thirty-three runnable applications show how a small Ruby JSON API and a JavaScript UI can grow from a todo list into products with real workflows. Each pair lives in `sample_appNN/api` and `sample_appNN/ui`, with its own [short guide](sample_app01/Readme.md). The API uses the **published [`mk_framework` Ruby gem](https://rubygems.org/gems/mk_framework)**; the UI uses the **published [`mkframe` npm package](https://www.npmjs.com/package/mkframe)**. Neither runtime resolves from the reference checkouts in `tmp/`.

Browse the [API framework source](https://github.com/makevoid/mk_framework) and [UI framework source](https://github.com/makevoid/mk_framework_ui). The latter documents components, Pug templates, DOM updates and its resource API. This repository is the runnable showcase: application code, fixtures, local artwork, request specs and a gallery that links every UI.

## Start in five minutes

You need Ruby **3.3+**, Bundler, Node **20.19+ or 22.12+**, and npm. From a fresh checkout:

```sh
bundle install
cd sample_app01
bundle exec rake setup
bundle exec rake dev
```

Open [Daybook](http://127.0.0.1:5181/) at `http://127.0.0.1:5181/`. Its JSON API listens on `http://127.0.0.1:9401`. `setup` installs the selected API's gems and the shared npm lockfile, applies migrations and adds guarded demo data. On later runs, start it with `cd sample_app01 && bundle exec rake dev`; starting never migrates or seeds. Press Ctrl-C to stop both owned processes.

To try another app, replace `sample_app01` with any directory in the catalog below. Each app has the same `setup`, `dev` and `spec` tasks. For example:

```sh
cd sample_app24
bundle exec rake setup
bundle exec rake dev
# UI:  http://127.0.0.1:5204/
# API: http://127.0.0.1:9424/
```

The default ports follow `UI = 5180 + app number` and `API = 9400 + app number`. Set `UI_PORT` and `API_PORT` when starting one pair if those ports are occupied. Logs go to `artifacts/development/` at the repository root. If you want only an API, go to `sample_appNN/api`, run `bundle install`, `bundle exec rake db:seed`, then `bundle exec rake dev` (Puma defaults to port 3000). The API README documents its endpoints and data rules.

## Browse the collection

The fastest tour is to seed and launch all apps, then open the gallery:

```sh
bundle install
bundle exec rake setup
bundle exec rake dev
# http://127.0.0.1:5180/samples.html
```

`rake setup` installs every API bundle, installs npm dependencies from `package-lock.json`, migrates and explicitly seeds each app. `rake dev` launches **33 Puma APIs and one Vite server**. It checks the needed ports before launching and stops its children on Ctrl-C. This uses more memory than one pair; start an individual app while developing. The collection UI runs on port 5180, and its links use `/sample_appNN/ui/`. APIs run on ports 9401–9433. Setup can be repeated: seed tasks guard existing demo collections, while each API remains responsible for its own data.

If another service already owns a collection port, select a different range: `UI_PORT=15180 API_BASE_PORT=19400 bundle exec rake dev` serves the gallery on 15180 and the APIs on 19401–19433. The Vite proxy follows those API ports automatically.

You can also start one pair from the repository root with `bundle exec rake 'start_app[24]'`. The quotes matter in shells such as zsh. `bundle exec rake seed` refreshes explicit demo fixtures for all pairs, while `bundle exec rake ui:build` builds the whole frontend collection.

## Pick a sample

The first six apps are compact enough to trace from an HTTP request through a controller, model and response handler. Later apps combine validation, transactions and retained history. Every row links to an app guide with exact start commands; its `api/README.md` is the detailed contract.

| Preview | App | What it demonstrates |
| --- | --- | --- |
| <a href="sample_app01/Readme.md"><img src="sample_app01/screenshots/thumb.jpg" alt="" width="200"></a> | [01 · Daybook](sample_app01/Readme.md) | Basic todos and JSON CRUD |
| <a href="sample_app02/Readme.md"><img src="sample_app02/screenshots/thumb.jpg" alt="" width="200"></a> | [02 · Tend](sample_app02/Readme.md) | Todo validation and request specs |
| <a href="sample_app03/Readme.md"><img src="sample_app03/screenshots/thumb.jpg" alt="" width="200"></a> | [03 · Forma](sample_app03/Readme.md) | Custom response envelopes |
| <a href="sample_app04/Readme.md"><img src="sample_app04/screenshots/thumb.jpg" alt="" width="200"></a> | [04 · Fieldnotes](sample_app04/Readme.md) | Blog posts, nested comments, parent scoping |
| <a href="sample_app05/Readme.md"><img src="sample_app05/screenshots/thumb.jpg" alt="" width="200"></a> | [05 · Current](sample_app05/Readme.md) | Kanban cards, validation, nested comments |
| <a href="sample_app06/Readme.md"><img src="sample_app06/screenshots/thumb.jpg" alt="" width="200"></a> | [06 · Elsewhere](sample_app06/Readme.md) | Weather client, deadlines, atomic cache refresh |
| <a href="sample_app07/Readme.md"><img src="sample_app07/screenshots/thumb.jpg" alt="" width="200"></a> | [07 · Lineup](sample_app07/Readme.md) | Kanban board, ordering, priorities, filters, archive and comments |
| <a href="sample_app08/Readme.md"><img src="sample_app08/screenshots/thumb.jpg" alt="" width="200"></a> | [08 · Gather](sample_app08/Readme.md) | Single-user ecommerce, product image uploads and a persistent cart |
| <a href="sample_app09/Readme.md"><img src="sample_app09/screenshots/thumb.jpg" alt="" width="200"></a> | [09 · VOLTÉ](sample_app09/Readme.md) | Fictional electric car inventory, charging specs and reservations |
| <a href="sample_app10/Readme.md"><img src="sample_app10/screenshots/thumb.jpg" alt="" width="200"></a> | [10 · Buildlog](sample_app10/Readme.md) | Developer journal, project portfolio and private publishing workbench |
| <a href="sample_app11/Readme.md"><img src="sample_app11/screenshots/thumb.jpg" alt="" width="200"></a> | [11 · Rolecraft](sample_app11/Readme.md) | Job board, employer submissions, moderation and private applications |
| <a href="sample_app12/Readme.md"><img src="sample_app12/screenshots/thumb.jpg" alt="" width="200"></a> | [12 · Reboot Market](sample_app12/Readme.md) | Electronics classifieds, photo uploads, private inquiries, saved searches and moderation |
| <a href="sample_app13/Readme.md"><img src="sample_app13/screenshots/thumb.jpg" alt="" width="200"></a> | [13 · Pinpoint](sample_app13/Readme.md) | Map directory, geographic filters, contributor history and transactional approval |
| <a href="sample_app14/Readme.md"><img src="sample_app14/screenshots/thumb.jpg" alt="" width="200"></a> | [14 · Studio Hours](sample_app14/Readme.md) | Timed resource bookings, Zurich availability, maintenance and transactional conflict prevention |
| <a href="sample_app15/Readme.md"><img src="sample_app15/screenshots/thumb.jpg" alt="" width="200"></a> | [15 · Pantry Table](sample_app15/Readme.md) | Recipes, private meal plans, pantry stock and derived shopping quantities |
| <a href="sample_app16/Readme.md"><img src="sample_app16/screenshots/thumb.jpg" alt="" width="200"></a> | [16 · Assembly](sample_app16/Readme.md) | Community events, workshop capacity, FIFO waitlists, organizer management and check-in |
| <a href="sample_app17/Readme.md"><img src="sample_app17/screenshots/thumb.jpg" alt="" width="200"></a> | [17 · Fairshare](sample_app17/Readme.md) | Private expense groups, exact splits, receipts, balances and reimbursements |
| <a href="sample_app18/Readme.md"><img src="sample_app18/screenshots/thumb.jpg" alt="" width="200"></a> | [18 · Signalboard](sample_app18/Readme.md) | Feedback, voting, moderation, duplicate merges, roadmap and releases |
| <a href="sample_app19/Readme.md"><img src="sample_app19/screenshots/thumb.jpg" alt="" width="200"></a> | [19 · Night Archive](sample_app19/Readme.md) | NASA discovery, private collections and observing journal |
| <a href="sample_app20/Readme.md"><img src="sample_app20/screenshots/thumb.jpg" alt="" width="200"></a> | [20 · Fieldwork](sample_app20/Readme.md) | Private plant collection, care schedules and growth journals |
| <a href="sample_app21/Readme.md"><img src="sample_app21/screenshots/thumb.jpg" alt="" width="200"></a> | [21 · Batchline](sample_app21/Readme.md) | Manufacturing, transactional material allocation, ordered operations, quality gates and dispatch across 13 models |
| <a href="sample_app22/Readme.md"><img src="sample_app22/screenshots/thumb.jpg" alt="" width="200"></a> | [22 · Edition](sample_app22/Readme.md) | Newsroom with custom manuscript and source forms, claim review, issue flatplans and immutable publication/correction history |
| <a href="sample_app23/Readme.md"><img src="sample_app23/screenshots/thumb.jpg" alt="" width="200"></a> | [23 · Matchday](sample_app23/Readme.md) | League operations with roster locks, scheduling conflicts, disputed scores, standings and knockout progression |
| <a href="sample_app24/Readme.md"><img src="sample_app24/screenshots/thumb.jpg" alt="" width="200"></a> | [24 · Digsite](sample_app24/Readme.md) | Excavation notebook with trench geometry, stratigraphy, find provenance and frozen interpretations |
| <a href="sample_app25/Readme.md"><img src="sample_app25/screenshots/thumb.jpg" alt="" width="200"></a> | [25 · Kinship](sample_app25/Readme.md) | Family history atlas with uncertain dates, evidence review, protected identity merges and frozen trees |
| <a href="sample_app26/Readme.md"><img src="sample_app26/screenshots/thumb.jpg" alt="" width="200"></a> | [26 · Playtest](sample_app26/Readme.md) | Tabletop lab with frozen prototypes, validated setups, session amendments and version-specific comparisons |
| <a href="sample_app27/Readme.md"><img src="sample_app27/screenshots/thumb.jpg" alt="" width="200"></a> | [27 · Common Ground](sample_app27/Readme.md) | Frozen approval ballots, exact-cent allocations and preserved recount history |
| <a href="sample_app28/Readme.md"><img src="sample_app28/screenshots/thumb.jpg" alt="" width="200"></a> | [28 · Biome](sample_app28/Readme.md) | Habitat grids, reproducible ecosystem seasons and exact historical branches |
| <a href="sample_app29/Readme.md"><img src="sample_app29/screenshots/thumb.jpg" alt="" width="200"></a> | [29 · Plotshare](sample_app29/Readme.md) | Connected garden plots, preserved crop history and exact shared water accounting |
| <a href="sample_app30/Readme.md"><img src="sample_app30/screenshots/thumb.jpg" alt="" width="200"></a> | [30 · Hexworld](sample_app30/Readme.md) | Fictional hex atlases, connected territories, directed rivers and preserved alternate histories |
| <a href="sample_app31/Readme.md"><img src="sample_app31/screenshots/thumb.jpg" alt="" width="200"></a> | [31 · Aqueduct](sample_app31/Readme.md) | Directed water networks, exact turn balances and reproducible scenario comparisons |
| <a href="sample_app32/Readme.md"><img src="sample_app32/screenshots/thumb.jpg" alt="" width="200"></a> | [32 · Nightjar](sample_app32/Readme.md) | Wildlife surveys, retained identification evidence and effort-aware seasonal comparisons |
| <a href="sample_app33/Readme.md"><img src="sample_app33/screenshots/thumb.jpg" alt="" width="200"></a> | [33 · Gridlight](sample_app33/Readme.md) | Hourly neighborhood energy, flexible task timing, battery dispatch and preserved comparisons |

### Suggested learning paths

- **Start with the request flow:** [Daybook](sample_app01/Readme.md) is direct CRUD; [Tend](sample_app02/Readme.md) adds validation and check-ins; [Forma](sample_app03/Readme.md) changes response envelopes. [Fieldnotes](sample_app04/Readme.md) introduces nested resources and parent scoping.
- **See operational rules:** [Studio Hours](sample_app14/Readme.md) rejects overlapping bookings; [Assembly](sample_app16/Readme.md) handles capacity and waitlists; [Batchline](sample_app21/Readme.md) allocates material and protects quality-gated dispatch.
- **Study durable decisions:** [Edition](sample_app22/Readme.md) freezes published issues; [Common Ground](sample_app27/Readme.md) preserves ballots and recounts; [Biome](sample_app28/Readme.md), [Hexworld](sample_app30/Readme.md), and [Gridlight](sample_app33/Readme.md) compare preserved simulation branches.
- **Explore distinctive interfaces:** [Pinpoint](sample_app13/Readme.md) is a map directory; [Digsite](sample_app24/Readme.md) draws trenches and stratigraphy; [Kinship](sample_app25/Readme.md) maps uncertain evidence; [Nightjar](sample_app32/Readme.md) connects sightings to survey effort.

## How the repository is organized

```text
sample_appNN/
  Readme.md       short description and commands for the pair
  Rakefile        setup, dev and spec from this directory
  api/            Rack app, Sequel models, migrations, seed, request specs
  ui/             Vite entry, MkFrame components, Pug, styles and artwork
frontend/         shared UI behavior for a few related workspaces
Rakefile          collection setup, tests and process supervision
samples.html      gallery for the all-app Vite server
tmp/              ignored reference checkouts; never a runtime dependency
```

Each API keeps its own `Gemfile` and `Gemfile.lock`. The root `Gemfile` supplies Rake for collection commands. The root `package.json` and lockfile install the UI tooling and `mkframe@0.1.0` from npm; there is no per-app npm install. Vite serves the selected UI at `/` when you run an app pair, or all UIs under their named paths in collection mode. It proxies `/api/backendN` to the matching Puma process, so the browser talks to its app through the same local origin.

The framework's route and response conventions are visible in the API source. Controllers accept and scope input, Sequel models enforce persistence rules, and response handlers format JSON. The UI source demonstrates MkFrame components and Pug templates around those APIs. The source is intentionally readable: each app retains domain code alongside its tests, instead of hiding behavior behind a shared showcase backend.

## Data and external services

Databases are local SQLite files under each API directory and are ignored by Git. `db:migrate` changes schema; `db:seed` adds illustrative fixtures. Tests use isolated databases, so running specs does not require deleting local demo data. Backends do not migrate or seed during boot. Some later apps contain demo accounts and protected workspaces; find their local credentials and boundaries in the relevant API README. The shop is a single-user demonstration with no checkout or payments, and car reservations send no outbound messages.

Most samples work entirely from seeded local data. The weather app can fetch live forecasts with `OPENWEATHERMAP_API_KEY`; Night Archive can fetch NASA data with `NASA_API_KEY`. Their seeded experiences and request specs do not require those keys. Pinpoint's map can load third-party map tiles in a browser. Generated decorative art is stored locally in each UI's `assets/` folder; its metadata sits next to the image.

## Verify or extend the showcase

```sh
bundle exec rake          # every API's request suite
bundle exec rake ui:build # all 33 UIs through Vite
cd sample_app14 && bundle exec rake spec # one API suite
```

Each API keeps its request and domain tests in `api/spec/`; several suites also check migrations and production boot. Run `bundle exec rake routes` inside an `api/` directory to inspect its compiled routes. If an API fails to start, inspect `artifacts/development/sampleN.log`; the paired UI log is `sampleN-ui.log`. An occupied port stops startup before this run launches anything.

Each app's `Readme.md` gives the shortest route to a running pair; its `api/README.md` describes the data and HTTP contract. The code and art are MIT licensed; see [LICENSE](LICENSE).
