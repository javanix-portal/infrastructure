# Application/platform contract v1

Accepted 2026-12-18. Applies to Skills, Pinmap and RWX. The IdP provides the identity side of this interface;
its server ports, registration configuration and persistence are documented in `service-idp`.
This contract defines requirements, not a claim that production exists. Local/prod readiness is tracked in
[the infrastructure README](../../README.md) and [TODO](../../TODO.md).
Each service's `docs/infra-contract.md` supplies its names, resources, callbacks and exceptions.

## Ownership

| Concern | Platform | Application |
|---|---|---|
| Namespace/network | Creates namespaces, labels, ingress controller and database access policies | Declares its ingress and app NetworkPolicy in its chart |
| PostgreSQL | CNPG cluster, database and login role per app, credentials, backups and recovery | Schema, Flyway migrations, readiness and connection pool |
| Identity | Stable IdP issuer/signing keys, OIDC client registration | OIDC client and app-owned accounts through the library SPI |
| Secrets | Creates local Secrets; production Sealed Secrets and controller key management | References Secret names and keys; mounts property files |
| Delivery | Installs pinned app chart versions, manages DNS/TLS and node | Publishes image/chart, app tests and runbooks |
| Telemetry | Collects metrics/logs, owns dashboards and future alerts/tracing | Emits metrics/logs and exposes private probes |
| Portal shell | Hosts public apps.json and icons | Reads runtime configuration using the shared widgets |

## Database

One CloudNativePG cluster in namespace `persistence`, one database and login role per app, not one schema per app.
Default host `postgres-rw.persistence.svc.cluster.local:5432`; host, port and database are non-secret chart values.
The app namespace needs `portal.dev/db-access=true`. The platform's Secret `pg-<app>` in `persistence`
and app-side `<app>-db` contain matching `username` and `password`; the app only mounts the latter.
Use schema `public` unless the service explicitly supports another schema. No pooler is assumed.
Flyway runs at startup with the app role; Hibernate validates, never generates the schema.
Applied migrations are append-only after the first real deploy. Before then V001 can be edited and development
DBs recreated explicitly; `helm rollback` does not reverse migrations. PostgreSQL major upgrades belong to the
platform and require app compatibility verification. The current major is recorded in [build standards](../standards/build.md).
Backups and restore belong to the platform; no RPO is promised until backup/restore has been verified.
A single node has no HA and accepts reboot/upgrade downtime.

## Identity

Confidential OIDC clients use authorization code + required PKCE, `client_secret_basic`, scopes `openid profile`,
no refresh token and no email scope. Register exact per-environment callback and post-logout URLs from the service contract.
The callback path is `/api/v1/auth/oidc/callback`; login starts at `/oauth2/authorization/idp`.
The app reads `sub` as the external identity key, requires `preferred_username`, and optionally reads `name`/`picture`.
Apps implement `PortalAccounts`; optional `AccountErasure` handles the IdP's account-deletion notice.
Server-side OIDC paths are `/oauth2/token`, `/oauth2/jwks`; browser paths are `/oauth2/authorize`, `/connect/logout`.
There is no discovery requirement: an unavailable IdP blocks new logins, not app startup or existing sessions.
`POST /api/v1/auth/logout` ends the app session and returns the RP-initiated logout URL. The IdP must accept an
otherwise valid old `id_token_hint` even after pruning its authorization row. Registration also includes the
back-channel logout URI used for logout/account-erasure notices; see the IdP and identity library docs.

| Chart value | Spring property |
|---|---|
| `auth.idp.issuer` | `portal.auth.idp.issuer` |
| `auth.idp.internalUrl` (optional server-side base URL) | `portal.auth.idp.internal-url` |
| `auth.idp.clientId` | `portal.auth.idp.client-id` |
| `auth.idp.existingSecret` (`client-secret` key) | mounted file `portal.auth.idp.client-secret` |
| `portal.appsUrl` | `portal.apps-url` |

Issuer, client ID and secret are required. The issuer must match `iss` exactly; do not append a slash.
The namespace needs `portal.dev/idp-client=true` when using the IdP's internal endpoint under its NetworkPolicy.
Security, sessions, CSRF, headers, errors and body limits are supplied by `com.javanix.portal:identity`/`web`.
Configure differences with `portal.security.*` or the supported SPI, not a copy of the security filter chains.
Library property and cookie semantics: [shared-java-libs](https://github.com/javanix-portal/shared-java-libs/blob/main/docs/wiring-an-app.md#configuration-and-extension-points).

### Shared authentication requirements

The identity library implements the common client security contract. These requirements are inherited by each app's
identity spec; the app adds its account storage/provisioning, public paths and domain export/deletion behaviour.

- Validate ID-token signature, issuer, audience, expiry and nonce; validate callback state. Use sub as external identity,
  require preferred_username, and never identify a user by display name. PKCE uses S256.
- Login failure creates no authenticated session and redirects to /login?error. A failed callback does not discard an
  already authenticated app session. Log only the exception class and an allowlisted OAuth code; unknown codes become other.
- App sessions are server-side, with an opaque SESSION cookie (HttpOnly, SameSite=Lax, Secure for HTTPS). The shared
  defaults use a 30-day server idle timeout and a cookie set for 30 days when created; cookie expiry does not roll on every request.
- Unsafe authenticated requests require XSRF-TOKEN / X-XSRF-TOKEN; missing/invalid CSRF is 403 and changes nothing.
  Anonymous protected requests are 401. No production profile/property/endpoint bypasses the IdP.
- POST /api/v1/auth/logout ends the app session and expires its cookie before browser navigation. It returns redirectUrl
  with the registered IdP end-session URL and ID-token hint, or / without a stored token/session. Repeated anonymous logout
  succeeds; CSRF is required when a session exists. IdP unavailability does not revive the app session.
- Only the ID-token hint needed for logout is retained in the session; provider access tokens are not an app identity store.
- Header, generic problem and request-limit semantics are implemented/tested by the identity/web libraries. Configure
  app-specific CSP/public paths through their properties/SPIs; do not copy the full header string into every app spec.
- App tests use shared OIDC/PostgreSQL test infrastructure, not an auth bypass or the developer's running database.

Verification: shared-library tests cover token/login failure handling, session/CSRF/logout and headers. App tests cover
its PortalAccounts/AccountErasure implementation, user isolation, public endpoints and domain data lifecycle.

## Configuration and secrets

Non-secret chart values render Spring configuration into a ConfigMap, loaded from `/config/`.
In Kubernetes deployments, Secrets mount into `/secrets` as files named after Spring properties (mode 0440), imported with `configtree:`.
Database keys become `spring.datasource.username`/`spring.datasource.password`; the OIDC key becomes
`portal.auth.idp.client-secret`. Do not put secret values in chart env entries, values, ConfigMaps, logs or docs. Host bootRun uses the ignored local environment file described in the development runbook.
Production uses Sealed Secrets; local `scripts/local/up.sh` creates Secrets. AOT bean conditions must be present
during the build, not only in a runtime ConfigMap.

## Ingress and networking

The app chart uses `portal-lib` from `shared-helm-charts`; its exact version/digest belongs in Chart.yaml/Chart.lock.
Port 8080 is public through ingress; port 8081 is management-only, never exposed by ingress.
Only the ingress controller may reach the public app port. Management access is limited to the configured monitoring
namespace and kubelet probes. Egress requirements are listed by each app; no universal egress allowlist is assumed.
Ingress terminates HTTPS, redirects HTTP in production and overwrites untrusted forwarded headers.
`server.forward-headers-strategy=framework` derives callback URLs and the Secure cookie from these headers.
Do not rewrite paths or override the app's security/cache headers. Support bodies up to the app's configured limit
(default 1 MiB); special paths such as Pinmap tiles may have additional requirements.
Controller class, annotations, TLS secret/ClusterIssuer and namespace selectors are deployment values.

## Runtime and observability

One replica, `Recreate`, uid 10001, read-only root, no capabilities, RuntimeDefault seccomp, no service-account token.
Resource requests/limits and JVM memory caps are service-specific and based on recorded measurements.
`javaOpts`, when provided, replaces the image's entire JAVA_TOOL_OPTIONS value.
Startup/readiness probes use `/actuator/health/readiness`; liveness uses `/actuator/health/liveness`, on port `management`
(8081, set during AOT and at runtime). `/actuator/**` is unavailable on public port 8080.
Expose only health probe groups and Prometheus on management. Prometheus metrics include JVM, process, HTTP and Hikari,
with `application=<app>` and version tags. Logs are ECS JSON on stdout; no secrets or user text above DEBUG.
Apps contain no ServiceMonitor, backup job, database StatefulSet or platform dashboard. Pinmap's app-owned jobs/PVCs
are explicit exceptions, not platform database resources. Tracing is deferred; the local monitoring stack is
[documented separately](../runbooks/observability-stack.md), and does not imply production monitoring exists.

## Portal configuration and releases

`GET /api/v1/portal` returns `{appsUrl}` to a signed-in client (401 anonymously, null when unconfigured).
Runtime URLs must not be baked into the frontend. The public apps.json is fetched without cookies and supports CORS
when needed. Its schema/cache behaviour is owned by [ui-widgets](https://github.com/javanix-portal/ui-widgets/blob/main/docs/apps-json.md);
portal hosting and legal URLs are described in [portal/README](../../portal/README.md).

One image contains backend and built frontend. CI builds the AOT jar and a jlink runtime on Alpine; native images
and the Java AOT cache are not used. Base images are digest-pinned; the npm token is a BuildKit secret.
Image/chart version comes from the same release tag `vX.Y.Z`: chart version/appVersion and image tag are X.Y.Z;
release images also get X.Y. No latest or push from main/PR. Image/chart packages must be readable by the cluster.
The chart defaults image.tag to Chart.appVersion. The shared release/CI machinery and version script belong to
[internal-ci](https://github.com/javanix-portal/internal-ci), not this repository.

## Local development

Use the portal's k3d IdP and CNPG database: `scripts/local/up.sh`, `db-forward.sh <app>` and each service's dev notes.
No alternate local Compose stack, dev login or authentication bypass. Use separate app hostnames to avoid collisions
between SESSION/XSRF-TOKEN cookies. Automated tests use isolated Testcontainers PostgreSQL and the shared OIDC stub,
never the developer's portal database. [Verification](#verification) defines the common checks.

## Verification

| Requirement | Verification scenario |
|---|---|
| Build baseline | Backend builds with the pinned baseline; ModulesTests/ArchitectureTests pass without growing frozen baselines |
| Spring AOT | bootJar contains AOT output; the image starts with AOT enabled and management on 8081 |
| One replica | Rendering replicaCount: 2 is rejected by chart schema |
| Secret files | Rendered manifests mount datasource/OIDC files; no secret values in env, values or ConfigMap |
| App chart scope | Rendered chart contains no platform DB, backup or monitoring objects; declared app jobs/PVCs are allowed |
| Release version | Tag v1.2.3 produces image 1.2.3, chart version/appVersion 1.2.3 and matching build info |
| Private management | Readiness/liveness and Prometheus work on 8081; public /actuator/health is 404 |
| Runtime portal URL | Signed-in /api/v1/portal returns the configured URL or null; anonymous access is 401 |
| Headers | Security headers cover API/static/error responses; configured CSP sources extend library defaults |
| Schema | Empty DB migrates and becomes ready; an entity/schema mismatch fails validation |
| No auth bypass | Missing required portal.auth.idp settings fail clearly; local development uses the real IdP |
| Image smoke | With isolated Postgres and dummy IdP configuration: readiness UP, info 200 where exposed, me 401, login redirects to issuer |
| Memory bounds | Record RSS after representative load; derive chart limits from measurements and recheck after Boot/JDK upgrades |


Run shared internal-ci chart/image checks plus the app-specific checks. A requirement is not evidence that a deployment was verified.
