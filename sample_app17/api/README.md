# Fairshare — App 17

A private household/trip expense ledger with integer-cent splits, receipt uploads,
participant balances, category totals and suggested reimbursements. The paired
MkFrame/Pug UI is `/sample_app17/ui/` at port 5180; API port 9417.
Uses published `mk_framework ~> 0.2.5` (verified latest on 2026-09-12).

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed  # explicit sample groups; preserves existing groups
bundle exec rake spec   # isolated request specs
bundle exec rake routes
PORT=9417 bundle exec rake dev
```

Demo owner: `traveler@fairshare.test` / `travel175889`. Signup creates another private
account with an empty notebook. Participant names are local ledger entries, not invited
accounts. Only the group owner can read or change any group data. Even admin-role
accounts have no override. Uploaded receipts also require their owner's session.
Passwords use salted PBKDF2; random hashed sessions expire after eight hours and use
HttpOnly/SameSite=Strict cookies. Writes require JSON.

## API

| Method | Path | Response / behavior |
| --- | --- | --- |
| GET / POST | `/sessions` | Current user / login with `email`, `password` |
| DELETE | `/sessions/current` | Revoke session |
| POST | `/accounts` | Register with `name`, `email`, `password` |
| GET | `/catalog` | Supported currencies and expense categories |
| GET / POST | `/groups` | Paginated owned groups / create group |
| GET | `/groups/:id` | Group, participants, expenses/shares, reimbursements, balances, suggestions, categories, `total_cents` |
| PATCH / PUT / DELETE | `/groups/:id` | Versioned group edit / delete empty group |
| POST | `/groups/:group_id/participants` | Add named participant |
| DELETE | `/participants/:id` | Remove unused participant, retaining at least two |
| POST | `/groups/:group_id/expenses` | Create nested expense and shares atomically |
| PATCH / PUT / DELETE | `/expenses/:id` | Versioned expense replacement / delete and recalculate |
| POST | `/groups/:group_id/reimbursements` | Record reimbursement that already happened |
| DELETE | `/reimbursements/:id` | Remove reimbursement record and recalculate |
| POST | `/uploads` | PNG/JPEG/WebP data URL in `data`, up to 5 MB; `{image_url}` |
| GET | `/uploads/:id` | Authenticated owner's receipt bytes |

Top-level `/participants`, `/expenses`, `/reimbursements` also accept creation with
`group_id`; nested endpoints always use the authorized URL parent. POST member updates
and POST `/:id/delete` compatibility remain available. Creates return 201, login and
other successful actions 200. Private inaccessible records return 404.

Group fields: `name`, `description`, `currency` (CHF/EUR/USD/GBP), `image_url`
(coast/alpine/city), initial `participants` array of 2–30 distinct names, and `version`
on edits. Currency cannot change after an expense or reimbursement exists.

Expense fields: `description`, `date` (YYYY-MM-DD), `category`, `payer_id`,
`amount_cents`, `split_mode`, optional owned `receipt_url`, and edit `version`.
On create and every edit, submit the selected split again. Omitted scalar fields
are preserved, but split arrays are required. For equal splits, submit distinct `participant_ids`. For custom splits, submit
`shares: [{participant_id,amount_cents}]` whose amounts add up exactly to the expense.
All participants, including payer, must belong to the group. A payer need not share
an expense. Supported categories: food, stay, transport, activities, supplies, other.

Money remains in integer minor units throughout storage/calculation. Amounts range
from 1 to 100,000,000 cents. Equal splits divide by selected participant count and
give remaining cents to participants in ascending ID order. For example, 1000 cents
among three people is 334/333/333; one cent among three is 1/0/0. Custom zero shares
are allowed. The browser converts decimal strings to cents without multiplying a
floating-point decimal amount. The API rejects fractional cents and invalid totals.

A participant balance is paid minus assigned share plus reimbursements sent minus
reimbursements received. Positive means money to receive; negative means money to
pay back. Balances sum to zero. Suggestions match debtors and creditors in stable
participant-ID order and settle every balance; they do not claim minimum transfer
count. Reimbursements accept `from_id`, `to_id`, `amount_cents`, `date`, optional `note`.
Overpayments remain visible as reversed balances. Expense/share replacements and
reimbursements use explicit transactions; stale edits return 409. Adding a participant
does not alter existing shares. Referenced participants cannot be removed.

One currency per group. No banks, currency conversion, invitations, payments or money
transfers. Recording a reimbursement only records what happened outside the app.

## Verification

From the sample collection root:

```sh
npm run build
```

## CLI alignment

Aligned with the published `mk_framework` 0.2.5 CLI. App-level `bundle exec rake`
starts Puma on port 3000; `HOST` and `PORT` override it. Use `rake spec` for
isolated checks. Root `bundle exec rake` checks all samples, and root
`bundle exec rake 'start_app[17]'` starts the paired frontend and API.

This backend is self-contained: migrations and `db/seeds.rb` run only through
explicit tasks, and local `UploadStore` owns image validation and storage.
Development data remains in `sample_app17.db`; `DATABASE_URL`, `DB_POOL_SIZE`
and `DB_POOL_TIMEOUT` configure deployment connections. Request specs load the
actual `config.ru` with a private in-memory database that ignores `DATABASE_URL`.
Existing domain transactions, seed guards, response envelopes and legacy POST
routes are preserved.
