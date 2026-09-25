# Buildlog — developer journal and project portfolio

Public frontend: `http://127.0.0.1:5180/sample_app10/ui/`. The journal includes Markdown with sanitized HTML and highlighted code, topic and series filters, reading estimates, project pages, screenshot galleries and related entries. The workbench manages drafts, private previews, publication, featured entries and uploads. Demo editor password: `admin105827`; override with `BUILDLOG_ADMIN_PASSWORD` on the backend.

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed
bundle exec rake spec
PORT=9410 bundle exec rake dev
```

`db:seed` explicitly creates six illustrative published entries and one private draft only when the entries table is empty. SQLite is persistent; tests use a private in-memory database. No external runtime services are required. The backend was scaffolded with the published MK Framework 0.2.5 CLI and extended with publishing relationships and bounded queries.

| Endpoint | Contract |
| --- | --- |
| `GET /entries` | Published entries; `kind`, `q`, `tag`, `series`, `limit`, `offset`; `{entries,total,limit,offset}` |
| `GET /entries/:slug` | Published full entry with tags, images and published related entries |
| `GET /catalog` | Public tags, series and article/project counts |
| `POST /admin_sessions` | `{password}` establishes an 8-hour HttpOnly, SameSite=Strict cookie |
| `GET /admin_sessions` | Check editor session |
| `DELETE /admin_sessions/current` | Revoke session with JSON `{}` |
| `GET/POST /admin_entries` | Private list / create; create returns `{entry}` with 201 |
| `GET/PATCH/PUT/DELETE /admin_entries/:id` | Private read, update, or delete |
| `POST /uploads` | Authenticated PNG/JPEG/WebP data URL upload, max 5 MB |
| `GET /uploads/:id` | Stored image bytes |

Entry fields: `title`, `slug`, `summary`, `body`, `kind` (`article`/`project`), `status` (`draft`/`published`), `cover`, `featured`, `series`, `source_url`, `demo_url`, `tags` (strings), `related_ids` (integers), and `images` (`{url,caption}`). Slugs are generated on create if omitted and stay stable on title edits. Relationship writes are transactional; deletion cascades through links, tags and screenshots. Uploaded assets have unguessable public URLs; private draft text and relationships require an editor session.

Aligned with the published CLI workflow on
2026-09-12 using `mk_framework` **0.2.5**. This backend is self-contained: local
upload validation, fixtures and `db/seeds.rb` require no repository support files.
The app-level default `bundle exec rake` starts Puma on **3000**; `HOST` and `PORT`
override it. Run `bundle exec rake spec` for isolated checks. Tests ignore
`DATABASE_URL`; development keeps `sample_app10.db`. Migrations and seeds run only
through explicit tasks.

From the parent repository, `bundle exec rake` checks all backends and
`bundle exec rake 'start_app[10]'` starts this pair at
`http://127.0.0.1:5190/` with API port **9410**. Startup does not migrate or seed.

Legacy POST member update/delete routes remain disabled. Entry and upload creates return 201; login/logout return 200. Entry deletion
returns `{deleted: true}` after the framework destroys the record once.
