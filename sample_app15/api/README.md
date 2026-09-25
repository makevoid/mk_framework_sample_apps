# Pantry Table — sample app 15

A recipe collection with private pantry stock, weekly meal plans and server-calculated shopping
lists. Paired MkFrame frontend: `http://127.0.0.1:5180/sample_app15/ui/`.
API port: **9415**. A distinct aubergine, coral and lavender design uses chunky rounded type,
tilted food photography, recipe cards and paper-like planning sheets.

```sh
bundle install
bundle exec rake db:seed  # explicit migration + illustrative recipes/accounts; preserves existing data
bundle exec rake spec    # isolated request tests
PORT=9415 bundle exec rake dev
```

Uses published `mk_framework` 0.2.5 (latest verified 2026-09-12), Sequel and SQLite.
Use `DATABASE_URL` for an alternate database. Boot never migrates or seeds.

| Local demo account | Password | Access |
| --- | --- | --- |
| cook@pantry.test | cook155667 | Own recipes, pantry and plan; starts with an illustrative plan |
| admin@pantry.test | admin155667 | Seed recipe author; can manage all recipes; own private pantry/plan |

New accounts start with empty private pantries and plans. Recipes and the ingredient catalog
are shared publicly. Only authors and administrators can edit/delete recipes; even administrators
see only their own pantry and meal plan. Passwords use salted PBKDF2-SHA256 and expiring, revocable
HttpOnly cookies. Registration cannot grant admin access.

## API

Writes take JSON; creates return 201. Update endpoints accept PATCH, PUT and legacy POST.
Deletes retain `POST /resource/:id/delete`. Errors use 400/401/403/404/409/422 JSON responses.

| Endpoint | Contract |
| --- | --- |
| `GET /catalog` | Ingredients, supported units, tags, meal slots and current date |
| `POST /ingredients` | Add a normalized, unique catalog `name`; signed-in accounts only |
| `GET /recipes` | `{recipes,total}`; `q`, `tag`, `max_minutes`, bounded `limit` and `offset` filters |
| `GET /recipes/:id?servings=2` | Recipe, ordered ingredient rows and preparation steps; server-scaled quantities |
| `POST /recipes`, `PATCH /recipes/:id`, `DELETE /recipes/:id` | Author/admin CRUD; transactional nested replacement; updates require `version` |
| `GET /pantry` | Current account's stock, ingredient names and units |
| `POST /pantry` | Set total `quantity` for `ingredient_id` + `unit`; replaces the previous amount for that unit |
| `DELETE /pantry/:id` | Remove own stock entry |
| `GET /planned_meals?week=YYYY-MM-DD` | Monday-normalized week with own planned meals and recipes |
| `POST /planned_meals`, `PATCH /planned_meals/:id`, `DELETE /planned_meals/:id` | Create, move, resize or remove own planned meal |
| `GET /shopping?week=YYYY-MM-DD` | Consolidated requirements, current pantry amounts, and quantities to buy |
| `GET /sessions`, `POST /sessions`, `DELETE /sessions/current` | Session status, login and logout |
| `POST /accounts` | Register with `name`, `email`, `password` |
| `POST /uploads`, `GET /uploads/:id` | Local PNG/JPEG/WebP photos up to 5 MB |

Recipe input: `title`, `description`, `servings` (1–100), `prep_minutes` (1–1440), `image_url`,
`tags`, `ingredients: [{ingredient_id,quantity,unit}]`, `steps: ["instruction", ...]`.
Ingredients and steps follow array order; saving replaces both arrays atomically. Each recipe
has 1–40 ingredient rows and 1–30 steps. The editor supports inserting, removing and reordering
rows while preserving typed values and file uploads. Optimistic versions prevent lost edits.
Recipe deletion returns 409 while any meal plan references it.

Plans take `recipe_id`, `date`, `meal` (`breakfast`, `lunch`, `dinner`) and `servings` (1–100).
Each account has one recipe per date/meal slot. Duplicates return 409. Updating changes the existing
slot, date or portion count. Recipes remain live references, so their edits affect derived lists.

## Quantities and shopping lists

The explicit unit set is `g`, `kg`, `ml`, `l`, `tsp`, `tbsp`, `piece`.
Conversions: 1 kg = 1000 g; 1 l = 1000 ml; 1 tsp = 5 ml; 1 tbsp = 15 ml.
Mass, volume and pieces remain separate, even for the same ingredient. There are no density guesses,
implicit cup conversions, ingredient synonyms, nutrition calculations or external catalogs.

For each ingredient/base unit, shopping calculations sum `recipe quantity × planned servings ÷
recipe servings` across the selected week, then subtract compatible pantry stock once, flooring
at zero. BigDecimal arithmetic is used for aggregation; quantities are displayed to three decimals.
The response includes `required`, `in_pantry`, and `to_buy` so users can inspect the calculation.
Stock is not consumed by planning or viewing the shopping list. Update pantry quantities explicitly.
Shopping checkmarks last for the current view; a printable list is available.

Photos and recipes are public; pantry and planning data are account-scoped. No grocery services,
recipe APIs, nutrition APIs, payments or outbound messages. Artwork uses GPT Image 2.5 Sunburst
high/xhigh, with local files and adjacent prompts/settings/request metadata.

## Validation

```sh
npm run build
```

Aligned with the published CLI workflow on
2026-09-12 using `mk_framework` **0.2.5**. Upload validation, fixtures and
`db/seeds.rb` are local to this backend. The app-level default `bundle exec rake`
starts Puma on **3000**; `HOST` and `PORT` override it. Use `bundle exec rake spec`
for tests, which ignore `DATABASE_URL` and use a private in-memory database.
Development keeps `sample_app15.db`; migrations and seeds run only through explicit
tasks, preserving the existing seed guards and transactions.

From the parent repository, `bundle exec rake` checks every backend, and
`bundle exec rake 'start_app[15]'` starts this pair at
`http://127.0.0.1:5195/` with API port **9415**. Startup does not migrate or seed.

Recipe edits preserve omitted scalar fields, but still require both `ingredients`
and `steps` arrays, which replace the nested rows atomically. Failed edits preserve
the recipe version and existing rows.
