# Nightjar — sample 32

A local wildlife field atlas with uncertain identifications, retained photographs, duplicate decisions and preserved seasonal survey effort. This paired example uses the published `mk_framework` Ruby gem for its JSON API and the published `mkframe` npm package for its frontend.

![Nightjar screenshot](screenshots/hero.jpg)

<table>
  <tr>
    <td width="33%"><img src="screenshots/shot1.jpg" alt="Nightjar screenshot 1"></td>
    <td width="33%"><img src="screenshots/shot2.jpg" alt="Nightjar screenshot 2"></td>
    <td width="33%"><img src="screenshots/shot3.jpg" alt="Nightjar screenshot 3"></td>
  </tr>
</table>

## Start from this directory

```sh
cd sample_app32
bundle install          # root development tools; first run only
bundle exec rake setup  # installs dependencies and seeds demo data
bundle exec rake dev
```

Open **http://127.0.0.1:5212/**. The API listens at **http://127.0.0.1:9432**. Press Ctrl-C to stop both processes. `UI_PORT` and `API_PORT` override the defaults. Setup is explicit and guarded: launching does not migrate or seed your database. On later runs, use `bundle exec rake dev` alone. Run `bundle exec rake spec` for this API's request tests.

The [API contract](api/README.md) describes endpoints, data rules and deployment settings. The [UI notes](ui/README.md) describe the frontend and artwork.
