# Rolecraft — developer and digital-product job board

Frontend: `http://127.0.0.1:5180/sample_app11/ui/`. Browse fictional companies and roles across design, frontend, backend, full-stack, DevOps, QA and product management. Combine database-backed filters for skills, discipline, experience, work style, location, employment type and annual salary. Candidates save roles and submit private applications; employers manage company profiles and listings; administrators review submissions in the hiring desk.

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed
bundle exec rake spec
PORT=9411 bundle exec rake dev
```

Seeding is explicit and runs only when users and jobs are empty. It creates three fictional companies, nine published roles, one pending role, and these local demonstration accounts:

| Account | Email | Password |
| --- | --- | --- |
| Administrator | `admin@rolecraft.test` | `admin112233` |
| Candidate | `candidate@rolecraft.test` | `candidate112233` |
| Northstar employer | `northstar@rolecraft.test` | `employer112233` |
| Form employer | `form@rolecraft.test` | `employer112233` |
| Canopy employer | `canopy@rolecraft.test` | `employer112233` |

Registration creates candidate or employer accounts; employers receive an editable company profile. Passwords use salted PBKDF2-SHA256 with 600,000 iterations. Sessions last eight hours, use hashed tokens in SQLite and HttpOnly, SameSite=Strict cookies, and are revoked on logout. HTTPS enables Secure cookies. Sign-in attempts are throttled per process. All writes require JSON. This is a local showcase with deliberate demo credentials and no external runtime services, payments, email, résumé parsing or recruitment integrations.

| Endpoint | Contract |
| --- | --- |
| `GET /jobs` | Live published jobs; `q`, `role`, `seniority`, `remote_policy`, `employment_type`, `location`, `currency`, `min_salary`, `skills`, `company_id`, `limit`, `offset` |
| `GET /jobs/:id` | Public live job with company, required/preferred skills and current candidate's saved/applied flags |
| `GET /companies`, `GET /companies/:id` | Public profiles; list supports bounded pagination |
| `GET /catalog` | Filter choices, skills and public counts |
| `POST /accounts` | `{name,email,password,role,company_name}`; company name required for employers |
| `POST /sessions`, `GET /sessions`, `DELETE /sessions/current` | Sign in, inspect current session, sign out (JSON `{}` for deletion) |
| `GET/POST /manage_jobs`, `GET/PATCH/PUT /manage_jobs/:id` | Own company's listings for employers; all listings for administrators |
| `GET /manage_companies`, `PATCH/PUT /manage_companies/:id` | Own company profile for employers; all companies for administrators |
| `GET/POST /saved_jobs`, `DELETE /saved_jobs/:id` | Candidate shortlist; create takes `{job_id}`, delete uses the job ID |
| `GET/POST /applications`, `PATCH/PUT /applications/:id` | Private application inbox, candidate submission, employer/admin status update |
| `POST /uploads`, `GET /uploads/:id` | Employer/admin logo upload as a PNG/JPEG/WebP data URL (max 5 MB), public unguessable image URL |

Lists return their named collection plus `total`, `limit` and `offset`; default page size is 25, maximum 100. Comma-separated `skills` match any supplied skill. `min_salary` compares annual salary minimums and requires a selected currency, with no currency conversion. Job fields include `title`, `description`, `role`, `seniority`, `location`, `remote_policy`, `employment_type`, integer `salary_min`/`salary_max`, `currency`, ISO `expires_at`, `status`, `company_id`, `required_skills` and `preferred_skills` arrays. Admins can additionally set `review_note`.

Employers can save drafts, submit pending listings and close roles. Only administrators can publish, reject or expire them. Editing a published role sends it back for review. Public reads exclude nonpublished or expired jobs; shortlists hide drafts, pending and rejected edits. Closed and expired shortlist entries remain removable. Applications require a currently live listing and allow one submission per candidate per job, with a 20–5000-character introduction and optional HTTP(S) portfolio URL. Statuses are `received`, `reviewing`, `shortlisted` and `rejected`; only the company's employer or an administrator can change them. Candidates see their own applications; employers see only their company's applicants.

Aligned with the published CLI workflow on
2026-09-12 using `mk_framework` **0.2.5**. This backend is self-contained: local
upload validation, fixtures and `db/seeds.rb` require no repository support files.
The app-level default `bundle exec rake` starts Puma on **3000**; `HOST` and `PORT`
override it. Run `bundle exec rake spec` for isolated checks. Tests ignore
`DATABASE_URL`; development keeps `sample_app11.db`. Migrations and seeds run only
through explicit tasks.

From the parent repository, `bundle exec rake` checks all backends and
`bundle exec rake 'start_app[11]'` starts this pair at
`http://127.0.0.1:5191/` with API port **9411**. Startup does not migrate or seed.

Legacy POST member update/delete routes remain disabled. Account, job, application and upload creates return 201; login/logout and the
idempotent saved-job action retain 200.
