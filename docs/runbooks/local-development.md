# Local application development

The platform lifecycle and optional GitHub OAuth credentials are described in [infrastructure](infrastructure.md).
Apps use the k3d IdP and CNPG database; their integration tests use isolated Testcontainers instead.
Each app's developer guide supplies its app name, host URL, environment file and extra settings.

## Host backend

1. From infrastructure, run scripts/local/up.sh. Check kubectl context is the intended local cluster.
2. In a separate terminal, run scripts/local/db-forward.sh <app>. Leave it running; it prints datasource exports.
3. From the service root, copy deploy/local/.env.example to the ignored deploy/local/.env where provided.
   Set any app-specific required values. Load that file and read the generated local OIDC client secret with:

```bash
set -a
. deploy/local/.env
set +a
APP=skills  # replace with the local app/client name
export PORTAL_AUTH_IDP_CLIENT_SECRET="$(kubectl -n "$APP" get secret "$APP-oidc" -o jsonpath='{.data.client-secret}' | base64 -d)"
```

4. In that shell, use the datasource exports printed by db-forward.sh, then run ./gradlew bootRun from backend/.
   Apply any app-specific profile from its developer guide.
5. For the built UI, run npm ci and npm run build in frontend/, then add -PfrontendDist=../frontend/dist to bootRun.
   The frontend build is optional for API-only work.

The widgets package requires registry access: [installation and tokens](https://github.com/javanix-portal/ui-widgets/blob/main/README.md#install-github-packages).
The Vite server on 5173 is useful for hot reload; OIDC callbacks land on the backend origin, so use the backend
URL for the complete signed-in flow. Separate app hostnames avoid SESSION/XSRF-TOKEN collisions (cookies ignore ports).

## Full local image

From infrastructure, run scripts/local/redeploy.sh <app>. It builds the sibling working tree, pushes a fresh local image
and upgrades that app's chart. Per-app values live in its deploy/local/ directory. App-owned Jobs/storage have their own runbooks.

## Development database reset

Only reset disposable local data after editing an unapplied/initial migration. Production migrations are append-only.
Check the kubectl context, stop the app, and use the actual CNPG primary pod for the following commands:

```bash
APP=skills                    # local database/role to recreate
PG_POD=postgres-1              # replace if the actual primary has another name
kubectl -n persistence exec "$PG_POD" -- psql -U postgres -c "DROP DATABASE $APP WITH (FORCE)"
kubectl -n persistence exec "$PG_POD" -- psql -U postgres -c "CREATE DATABASE $APP OWNER $APP"
```

Role and Secrets survive; restarting the app reapplies Flyway. Pinmap also needs its GeoNames import rerun.
