# Hexworld UI

A fictional world atlas with painted hex terrain, connected faction borders, directed rivers and preserved alternate histories. This frontend uses the published `mkframe` npm package, with its app-specific components, Pug templates, styles and local assets in this directory. It calls the paired [JSON API](../api/README.md) through Vite's `/api/backend30` proxy.

From `sample_app30`, run `bundle exec rake setup` once, then `bundle exec rake dev` and open **http://127.0.0.1:5210/**. From the repository root, `bundle exec rake 'start_app[30]'` starts the same pair. The all-app gallery serves this UI at `/sample_app30/ui/` on port 5180. Run `npm run build` from the repository root to build all frontends against the published package. Image files and their generation metadata, where present, live in `assets/`.
