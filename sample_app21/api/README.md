# Batchline — Sample 21 (idea 28)

Plan materials, coordinate the workshop and follow each batch from its first cut to final dispatch.

A complete local staff workspace built with published `mk_framework 0.2.5`,
SQLite and a paired MkFrame/Pug frontend. It has **13 models, 50 controllers,
50 response-only handlers and 14 migrations**. The CLI supplied the initial
scaffold; application-specific catalog and transactional workflows extend it.

## Run

```sh
# In sample_app21:
bundle install
bundle exec rake db:migrate
# Optional illustrative data; this explicitly seeds a completely empty workspace:
bundle exec rake db:seed
bundle exec rake spec
# From the repository root:
bundle exec rake 'start_app[21]'
```

Open http://127.0.0.1:5201/ (API: http://127.0.0.1:9421).
The collection path is `/sample_app21/ui/`. `DATABASE_URL`, `HOST`, `PORT`,
`DB_POOL_SIZE` and `DB_POOL_TIMEOUT` configure the backend. Starting the app
never migrates or seeds. The app-level default Rake task starts Puma on 3000;
repository-level `bundle exec rake` runs every backend suite.

This is an unauthenticated, shared local staff demonstration: all records are
visible and editable by the local operator where the API permits editing.
There are no accounts, outbound messages, payments or external service calls.
Use fictional member/supplier data. Activity timestamps are UTC; loan and due
dates use the server's local calendar date. Seeds preserve every existing record
and do nothing if any domain table already contains data.

## Registers and models

| Resource | Access | Fields |
| --- | --- | --- |
| `suppliers` | Create, read, update, delete | `name`, `contact`, `lead_days` |
| `materials` | Create, read, update, delete | `name`, `sku`, `unit`, `reorder_point` |
| `stock_lots` | Read-only history | `name`, `material_id`, `supplier_id`, `quantity`, `reserved` |
| `products` | Create, read, update, delete | `name`, `sku`, `description` |
| `components` | Create, read, update, delete | `product_id`, `material_id`, `quantity` |
| `workstations` | Create, read, update, delete | `name`, `description`, `status` |
| `work_orders` | Create, read, update, delete | `name`, `product_id`, `quantity`, `due_on`, `status` |
| `reservations` | Read-only history | `work_order_id`, `stock_lot_id`, `quantity`, `status` |
| `operations` | Create, read, update, delete | `work_order_id`, `workstation_id`, `name`, `position`, `status` |
| `production_runs` | Read-only history | `work_order_id`, `operation_id`, `quantity`, `notes` |
| `quality_checks` | Read-only history | `work_order_id`, `result`, `notes` |
| `shipments` | Read-only history | `work_order_id`, `name`, `quantity` |
| `audit_events` | Read-only history | `name`, `entity`, `entity_id`, `details` |

Every model also has `id`, `version`, `created_at` and `updated_at`.
Foreign keys protect referenced records from deletion. Unique database indexes
protect SKUs, recipe component pairs, operation positions, running workstation occupancy, production runs and shipments.

## API contract

- `GET /RESOURCE?limit=25&offset=0&q=TEXT&status=STATE` returns
  `{records: [...], total: N}`. Stable ID order; limit 1–100 and bounded offset.
  Text searches all string columns and a numeric query also matches the row ID;
  related record names are displayed in the UI but are not joined into text search.
- `GET /RESOURCE/:id` returns `{record: {...}}`.
- `POST /RESOURCE` creates editable records (201, raw record).
- `PATCH`, `PUT` and legacy `POST /RESOURCE/:id` accept partial allowlisted fields
  plus the current integer `version` (200, raw record). Stale edits return 409.
- `DELETE /RESOURCE/:id` and legacy `POST /RESOURCE/:id/delete` return
  `{deleted: true}`; foreign-key history is preserved with HTTP 409.
- `GET /dashboard` returns derived metrics, attention rows and recent activity.
- `GET /catalog` returns `{catalogs: {...}, totals: {...}, limit: 1000}` for
  relation selectors and related-record panels. These convenience views are capped
  at the first 1,000 rows per register; paginated register APIs cover the full data.
- `POST /actions` accepts `action` plus the fields below, returning HTTP 200 and
  `{record: {...}, message: "... completed"}`.

Send `Content-Type: application/json` for writes (including bodyless DELETE).
Malformed types/dates return 400, missing records 404, rejected state transitions
or uniqueness/reference conflicts 409, and model validation errors 422. Omitted
editable fields are preserved. Workflow-managed status fields are filtered from
ordinary edits; history resources expose only index/show.

| Action | Input besides `action` | Behavior |
| --- | --- | --- |
| `receive_stock` | `name`, `material_id`, `supplier_id`, `quantity` | Create a traceable stock lot in integer material units. |
| `reserve` | `id` | Allocate every recipe component in receipt order. A shortage leaves the entire order unchanged. |
| `cancel_order` | `id` | Cancel draft or reserved work and release its material reservations. |
| `start_operation` | `id` | Earlier steps must be complete, and the workstation must be free and ready. |
| `finish_operation` | `id`, `notes` | Record the complete batch. The final step consumes reserved materials and opens quality review. |
| `quality_check` | `id`, `result`, `notes` | Failed batches stay blocked until a later passing inspection. |
| `ship` | `id`, `name` | Record a whole-batch dispatch after quality approval. |

All operational writes, guards and audit entries share `BEGIN IMMEDIATE`.
Failed actions leave every related record unchanged. Controllers delegate data
access to the local Catalog and Workflow modules; handlers serialize raw values
without queries or writes. Domain methods live in named `workflow/` files.

## Workflow boundaries

Quantities are positive integers expressed in each material's unit. Receipts
create immutable lots; allocation uses oldest lot IDs first. A work order needs a
recipe and at least one operation. Recipe requirements are reserved together or
fully rolled back. Unstarted cancellation releases stock; started work cannot be
cancelled. Recipes are locked until related work is cancelled or shipped.

Operations run in position order and exclusively occupy a ready workstation.
Finishing the final operation consumes reservations exactly once and queues the
whole batch for quality review. Failed quality blocks dispatch until a subsequent
passing inspection. Dispatch records the entire order quantity once. Partial
production, scrap quantities, unit conversions, split shipments and carrier
integrations are outside this sample. A quality reinspection records findings;
it does not manufacture an additional rework run.

## Verification and artwork

`bundle exec rake` at the repository root includes these request specs. Request
tests always use private in-memory databases, ignoring `DATABASE_URL`.

Two local images live in `../ui/assets`: `workspace-hero.webp`
(Sunburst xhigh) and `workspace-detail.webp` (Sunburst high), both 1536×1024.
The required Ruby/fal tool generated them. Adjacent JSON preserves prompts,
request IDs, model and settings; the shared manifest retains the prompt set.
