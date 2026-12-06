# Edition — sample 22

An independent newsroom with manuscript dossiers, evidence review, picture permissions, issue flatplans and protected publication history. This paired example uses the published `mk_framework` Ruby gem for its JSON API and the published `mkframe` npm package for its frontend.

![Edition screenshot](screenshots/hero.jpg)

<table>
  <tr>
    <td width="33%"><img src="screenshots/shot1.jpg" alt="Edition screenshot 1"></td>
    <td width="33%"><img src="screenshots/shot2.jpg" alt="Edition screenshot 2"></td>
    <td width="33%"><img src="screenshots/shot3.jpg" alt="Edition screenshot 3"></td>
  </tr>
</table>

## Start from this directory

```sh
cd sample_app22
bundle install          # root development tools; first run only
bundle exec rake setup  # installs dependencies and seeds demo data
bundle exec rake dev
```

Open **http://127.0.0.1:5202/**. The API listens at **http://127.0.0.1:9422**. Press Ctrl-C to stop both processes. `UI_PORT` and `API_PORT` override the defaults. Setup is explicit and guarded: launching does not migrate or seed your database. On later runs, use `bundle exec rake dev` alone. Run `bundle exec rake spec` for this API's request tests.

The [API contract](api/README.md) describes endpoints, data rules and deployment settings. The [UI notes](ui/README.md) describe the frontend and artwork.
