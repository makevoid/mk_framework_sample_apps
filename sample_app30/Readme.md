# Hexworld — sample 30

A fictional world atlas with painted hex terrain, connected faction borders, directed rivers and preserved alternate histories. This paired example uses the published `mk_framework` Ruby gem for its JSON API and the published `mkframe` npm package for its frontend.

## Start from this directory

```sh
cd sample_app30
bundle install          # root development tools; first run only
bundle exec rake setup  # installs dependencies and seeds demo data
bundle exec rake dev
```

Open **http://127.0.0.1:5210/**. The API listens at **http://127.0.0.1:9430**. Press Ctrl-C to stop both processes. `UI_PORT` and `API_PORT` override the defaults. Setup is explicit and guarded: launching does not migrate or seed your database. On later runs, use `bundle exec rake dev` alone. Run `bundle exec rake spec` for this API's request tests.

The [API contract](api/README.md) describes endpoints, data rules and deployment settings. The [UI notes](ui/README.md) describe the frontend and artwork.
