# portal (start page and apps.json)

Part of the infrastructure repository (not a service of its own). The start page of the Javanix apps: logo, a tile per app, and the public `apps.json` the app switcher reads. A static site
served by nginx; no backend and no sign-in of its own. A tile opens the app's sign-in start URL
(`/oauth2/authorization/idp`), so a session at the identity provider signs the user in without another click; this is
also why `apps.json` `url` values point at that path (the switcher then behaves the same way).

- `site/`: `index.html`, `portal.css`, `portal.js`, `apps.json` (contract: `ui-widgets/docs/apps-json.md`), `icons/`, logo.
- `deploy/`: `Dockerfile` (context = this directory) and `nginx.conf` (CSP, CORS for `apps.json` and icons).
- Local: `scripts/local/up.sh` publishes `site/` as ConfigMaps behind Traefik on
  <http://portal.localhost:9000/> (and `apps.localhost:9000`, the host the apps' `portal.apps-url` points at).
- Adding an app: an entry in `site/apps.json` and an icon in `site/icons/`.
