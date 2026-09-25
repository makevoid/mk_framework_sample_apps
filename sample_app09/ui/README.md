# VOLTÉ UI

A considered collection of pre-owned electric sport sedans and sculptural performance coupes. Find the drive that feels like you. This frontend uses the published `mkframe` npm package, with its app-specific components, Pug templates, styles and local assets in this directory. It calls the paired [JSON API](../api/README.md) through Vite's `/api/backend9` proxy.

From `sample_app09`, run `bundle exec rake setup` once, then `bundle exec rake dev` and open **http://127.0.0.1:5189/**. From the repository root, `bundle exec rake 'start_app[9]'` starts the same pair. The all-app gallery serves this UI at `/sample_app09/ui/` on port 5180. Run `npm run build` from the repository root to build all frontends against the published package. Image files and their generation metadata, where present, live in `assets/`.
