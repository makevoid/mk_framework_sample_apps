# Signalboard — App 18

A public feedback board, four-column roadmap, and chronological changelog with a private maintainer desk. The paired MkFrame/Pug UI uses orange acrylic signal sculptures, white industrial surfaces, compact voting cards, and custom local icons.

Open http://127.0.0.1:5180/sample_app18/ui/ with the collection running. API: http://127.0.0.1:9418.

| Account | Email | Password |
| --- | --- | --- |
| Community member | member@signalboard.test | member186990 |
| Maintainer | admin@signalboard.test | admin186990 |

```sh
bundle install
bundle exec rake db:seed # explicit migration + illustrative accounts and content
bundle exec rake spec   # isolated request specs
PORT=9418 bundle exec rake dev
```

Uses published `mk_framework` 0.2.5, SQLite, local PBKDF2 passwords, hashed eight-hour cookie sessions, and PNG/JPEG/WebP uploads up to 5 MB. Boot never seeds or migrates. Tests use an in-memory database.

## API contract

Every write sends JSON. Creates return 201, session creation and other successful actions return 200. PATCH and PUT update members; POST member updates and POST `/:id/delete` remain supported. Versioned edits require the current integer `version`; stale versions return 409.

| Resource | Behavior |
| --- | --- |
| `GET/POST /sessions`, `DELETE /sessions/current`, `POST /accounts` | Local sign in, sign out, and member-only signup |
| `GET /catalog` | Statuses, topic tags, public roadmap counts |
| `GET /requests` | `{requests, total}`; literal `q`, `tag`, `status`, `mine=true`, `sort=votes/newest`, bounded `limit` 1–100 and `offset` |
| `GET /requests/:id` | `{request, comments, history, release}` with author names and current user's vote |
| `POST /requests`, `PATCH/PUT /requests/:id`, `DELETE /requests/:id` | Submit, edit, moderate, and delete ideas |
| `POST /votes` | `{request_id}`; idempotent, one vote per user per accepted idea |
| `DELETE /votes/:request_id` | Remove only the current user's vote |
| `POST /comments`, `PATCH/PUT/DELETE /comments/:id` | Discussion with author/maintainer editing and deletion |
| `POST /merges` | Maintainer-only `{source_id, target_id}` |
| `GET/POST /releases`, `GET/PATCH/PUT/DELETE /releases/:id` | Public published releases; private drafts and management for maintainers |
| `POST /uploads`, `GET /uploads/:id` | Upload `{data: data-URL}`; returns `{image_url}` |

Ideas have `title`, `description`, `tag`, `image_url`, and `status`. Tags are experience, integrations, performance, and accessibility. Statuses are pending, under_review, planned, in_progress, shipped, declined, and merged. New ideas and author edits enter moderation. Pending/declined ideas are visible only to their author and maintainers; screenshots follow the same visibility. Only maintainers change statuses. Accepted ideas support public discussion and voting. Authors may delete their pending ideas; maintainers may delete unmerged ideas.

Duplicate merges use SQLite immediate transactions. Comments move to the destination, votes are deduplicated by user, the source becomes read-only with a destination link, and both histories record the merge. Merged records cannot be deleted, preserving audit history. Release links are allowed only for shipped ideas, and unpublished release details stay private. Ranked queries sort the entire dataset before pagination. The roadmap displays up to 100 ranked ideas; full filtered lists remain available from the feedback board.

No GitHub, Slack, outbound messages, payments, or external authentication.


## CLI alignment

Aligned with the published `mk_framework` 0.2.5 CLI. App-level `bundle exec rake`
starts Puma on port 3000; `HOST` and `PORT` override it. Use `rake spec` for
isolated checks. Root `bundle exec rake` checks all samples, and root
`bundle exec rake 'start_app[18]'` starts the paired frontend and API.

This backend is self-contained: migrations and `db/seeds.rb` run only through
explicit tasks, and local `UploadStore` owns image validation and storage.
Development data remains in `sample_app18.db`; `DATABASE_URL`, `DB_POOL_SIZE`
and `DB_POOL_TIMEOUT` configure deployment connections. Request specs load the
actual `config.ru` with a private in-memory database that ignores `DATABASE_URL`.
Existing domain transactions, seed guards, response envelopes and legacy POST
routes are preserved.
