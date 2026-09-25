# Pantry Table UI

Recipes, pantry stock and a weekly meal plan that comes together in one shopping list. This frontend uses the published `mkframe` npm package, with its app-specific components, Pug templates, styles and local assets in this directory. It calls the paired [JSON API](../api/README.md) through Vite's `/api/backend15` proxy.

From `sample_app15`, run `bundle exec rake setup` once, then `bundle exec rake dev` and open **http://127.0.0.1:5195/**. From the repository root, `bundle exec rake 'start_app[15]'` starts the same pair. The all-app gallery serves this UI at `/sample_app15/ui/` on port 5180. Run `npm run build` from the repository root to build all frontends against the published package. Image files and their generation metadata, where present, live in `assets/`.
