# portal (start page and apps.json)

Part of the infrastructure repository (not a service of its own). The start page of the Javanix apps: logo, a tile per app, and the public `apps.json` the app switcher reads. A static site
served by nginx; no backend and no sign-in of its own. A tile opens the app's sign-in start URL
(`/oauth2/authorization/idp`), so a session at the identity provider signs the user in without another click; this is
also why `apps.json` `url` values point at that path (the switcher then behaves the same way).

- `site/`: `index.html`, `portal.css`, `portal.js`, `apps.json` (contract: `ui-widgets/docs/apps-json.md`), `logo.svg` (also the favicon). The apps' icons are not here: each app serves its own `/icon.svg`.
- `deploy/`: `Dockerfile` (context = this directory) and `nginx.conf` (CSP, CORS for `apps.json`).
- Local: `scripts/local/up.sh` publishes `site/` as ConfigMaps behind Traefik on
  <http://portal.localhost:9000/> (and `apps.localhost:9000`, the host the apps' `portal.apps-url` points at).
- Adding an app: an entry in `site/apps.json` whose `icon` is the app's own `https://<app host>/icon.svg` (the app serves `frontend/public/icon.svg` without a session; the app's `portal.security.csp.img-src` must allow the other apps' origins for the switcher to draw it there).

## Legal pages

The one place that describes the legal setup of the whole portal (the apps' `legal-pages` changes only point here).

**Decisions (owner, 2026-12-11).** No cookie banner and no analytics: only strictly necessary cookies (`SESSION`, `XSRF-TOKEN`) and local preferences are used. GitHub avatars are not proxied (named in the policy). One Privacy Policy and one Terms of Use for the IdP and all apps, English only, template wording (not legal advice; have a lawyer read it before the first public deploy).

**Pages.** `site/privacy.html` and `site/terms.html` are generated, never edited by hand:

```bash
node ../../ui-widgets/scripts/render-legal-html.mjs legal/facts.json site   # from portal/, Node 22+
```

- `legal/facts.json` holds everything specific: operator, contact, `updated` (shown on the pages as "Last updated"), what each app stores (`appData`) and the third parties with why and when (`thirdParties`). The wording template is `ui-widgets/scripts/legal-texts.mjs`.
- When an app starts storing something new or calls a new third party: edit `facts.json`, set `updated`, regenerate, commit the HTML.
- `site/legal.css` is hand-written (the CSP forbids inline code). nginx serves `/privacy` as `privacy.html`.

**Links.** The apps do not configure them. `site/apps.json` has a `portal` object (`privacyUrl`, `termsUrl`, contract in `ui-widgets/docs/apps-json.md`); the apps read it with `useApps().portal` and show `LegalLinks` on the sign-in screen and rows in Settings > About. The IdP serves its own HTML, so it alone has config for the two page URLs (`idp.legal.*`). Production values of all of these must be set when the portal's real host is known.

**Account deletion is portal-wide.** The app's dialog is the only confirmation (it says that the export covers one app while the deletion covers all). On confirm the app's frontend sends `POST /account/delete` to its own backend (CSRF-protected); the shared identity library calls the IdP server to server (`POST <issuer>/account/erase`, HTTP Basic with the app's client credentials and the user's ID token as `id_token_hint`, no token ever in a URL); the IdP erases the identity at once and answers with `idp.account-deleted-url` (`/#account-deleted` on the portal, which shows a notice without script), where the app sends the browser. Each app's data is erased by the IdP's back-channel notice (`urn:javanix-portal:event:account-deleted`, handled by `AccountErasure`, retried for 30 days). Design: `service-idp/docs/account-deletion.md`. Each app needs its `idp.backchannel-logout-uris.<key>` set at the IdP and its NetworkPolicy open to the `idp` namespace (both directions).

**Open.** Lawyer review; hosting provider and production log retention are not named yet (the text says logs are size-limited); whether an EU representative (GDPR Art. 27) is needed for an operator in Ukraine; push subscriptions in RWX must be added to `facts.json` when they land.
