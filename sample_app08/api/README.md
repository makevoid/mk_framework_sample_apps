# Gather — single-user ecommerce API

Aligned with the published MK Framework 0.2.5 `mk_frame_init` structure, extended with products, image uploads and a persistent shared cart. There is no checkout, payment, account or order system.

```sh
bundle install
bundle exec rake db:migrate
bundle exec rake db:seed   # optional; only seeds an empty catalog
bundle exec rake spec
PORT=9408 bundle exec rake dev
```

The paired frontend is `../ui/` from this directory. From the repository
root, `bundle exec rake 'start_app[8]'` starts this pair; `bundle exec rake dev`
starts the collection at `http://127.0.0.1:5180/samples.html`.

The app depends on the published `mk_framework` gem (`~> 0.2.5`) and is self-contained:
its database connection, migration/seed tasks and fixtures live in this directory.

After explicit migration, `bundle exec rake` (or `bundle exec rake dev`) starts Puma
on port 3000; `HOST` and `PORT` override the bind. App-level `rake spec` runs tests;
root `bundle exec rake` checks all backends. Boot and development tasks never
migrate or seed. `db:seed` loads local fixtures transactionally only when the main
table is empty. Datetimes use UTC; `DATABASE_URL`, `DB_POOL_SIZE` and
`DB_POOL_TIMEOUT` configure deployment connections. Tests ignore `DATABASE_URL`.

Legacy POST update/delete routes remain disabled. Use PATCH/PUT and DELETE for
member mutations. Controllers prepare records for one framework lifecycle write;
handlers receive raw data and format responses without database access.

| Method | Path | Behavior |
| --- | --- | --- |
| GET | `/products?limit=24&offset=0&category=Ceramics` | Paginated `{products: [...]}` |
| POST | `/products` | Create a product; 201 `{product: {...}}` |
| GET / PATCH / PUT / DELETE | `/products/:id` | Product CRUD; `{product: {...}}` |
| POST | `/uploads` | JSON `{data: "data:image/png;base64,..."}`; 201 `{image_url: "/uploads/<id>"}` |
| GET | `/uploads/:id` | Stored PNG, JPEG or WebP bytes with immutable cache headers and `nosniff` |
| GET | `/cart` | `{items, quantity, total_cents}` with product details and line totals |
| POST | `/cart_items` | `{product_id, quantity}`; merges repeated additions |
| PATCH / PUT | `/cart_items/:id` | `{quantity}` replaces quantity |
| DELETE | `/cart_items/:id` | Remove an item |

Products require `name`, `description`, `price_cents`, `image_url`, `category`, and `stock`. Prices are nonnegative integer cents, displayed in CHF by the sample UI. Image URLs are returned by `/uploads`; illustrative seed products use keys for the frontend's local generated artwork. Uploaded files are stored as SQLite blobs, so they survive restarts and need no separate writable media directory. Supported uploads are PNG/JPEG/WebP, with matching signatures, up to 5 MB. The JSON request limit is 8 MB to accommodate base64 encoding; SVG is rejected.

Cart writes validate quantity (1–999), check available stock, and merge under an immediate SQLite transaction. Totals are calculated on the server from current prices. The cart does not reserve or decrement stock. Deleting a product cascades to its cart items. All clients share the same cart, deliberately matching this single-user sample.

Migrations are explicit. Tests use private in-memory SQLite databases and ignore `DATABASE_URL`. Normal runs use `sample_app8.db`, or `DATABASE_URL`. This is a local unauthenticated sample; its product management endpoints are intended for its single owner.

`spec/request/products_spec.rb` covers generated CRUD. `cart_spec.rb` verifies cart merging, updates, removal, stock errors, authoritative totals, product deletion, image round trips, invalid formats, and size limits.

Cart creates/updates keep merging and stock checks inside an immediate transaction
in the local `CartOperations` module, returning raw attributes after the explicit
write. Cart deletion returns the selected model for framework destruction. Local
`UploadStore` retains the existing byte/signature and size validation without a
shared repository dependency. Request specs load the actual `config.ru` and cover
PUT persistence, rollback, single writes and image byte round trips.
