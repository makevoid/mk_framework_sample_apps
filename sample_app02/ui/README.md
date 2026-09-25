# Tend UI

A ritual garden with weekly goals, dated check-ins, undo and room to rest. This frontend uses the published `mkframe` npm package, with its app-specific components, Pug templates, styles and local assets in this directory. It calls the paired [JSON API](../api/README.md) through Vite's `/api/backend2` proxy.

From `sample_app02`, run `bundle exec rake setup` once, then `bundle exec rake dev` and open **http://127.0.0.1:5182/**. From the repository root, `bundle exec rake 'start_app[2]'` starts the same pair. The all-app gallery serves this UI at `/sample_app02/ui/` on port 5180. Run `npm run build` from the repository root to build all frontends against the published package. Image files and their generation metadata, where present, live in `assets/`.
