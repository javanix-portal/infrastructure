# Platform open work

Reviewed against local values/scripts, dashboards and service integration. No production installation or recovery was exercised
in this documentation review. Service-specific implementation/checklists stay in their repositories; shared procedures are in
[runbooks](docs/runbooks/README.md).

## Production setup and verification

- [ ] Provision the VPS/k3s node and production environment values; define who executes pinned application upgrades.
- [ ] Configure and verify DNS, TLS/cert-manager, HTTP-to-HTTPS redirects and trusted forwarded headers.
- [ ] Provision sealed app/database/client Secrets and preserve the Sealed Secrets controller key.
- [ ] Configure and exercise CNPG backups/recovery; agree recovery objectives and record an actual recovery rehearsal
  using [database recovery](docs/runbooks/database-recovery.md).
- [ ] Deploy monitoring with production persistence/ingress; define alert destinations and thresholds with the owner.
- [ ] Supply production `apps.json` and legal facts/URLs instead of local hosts/placeholders.
- [ ] Configure production IdP client/back-channel/account-deleted URLs and required namespace/network access;
  exercise cross-app login, logout and account deletion with the service checklists.
- [ ] Define and exercise ingress rate limits for API/public endpoints and pre-login session creation, including Pinmap's public geo/share paths.
  Current application size/time/result bounds do not replace frequency limits.

## Observability and capacity

- [ ] Verify pod metric discovery, namespace labels and collector access for the deployed apps; decide whether explicit opt-out is needed.
- [ ] Configure and exercise alerts for backup failures/age, certificates, IdP reachability, restarts/OOM, node disk and availability.
- [ ] Add production per-PVC usage/capacity views and disk-growth forecasting; local-path/k3d volumes share node disk.
- [ ] Agree JVM dashboard defaults and whether quiet applications need request/access logging.
- [ ] Measure app/node memory on the target architecture, including Pinmap nginx/import Jobs and bounded account exports.

## Data and application integration

- [ ] Decide the database locale policy before creating production databases. C-locale non-ASCII case folding currently needs
  Pinmap's ICU workaround; track its remaining primary-name ranking fix in the Pinmap TODO.
- [ ] Verify Pinmap production StorageClass/PVC, map-data egress and nginx/Jobs diagnostics.
- [ ] At the next Boot upgrade, check forwarded-header property support across IdP, shared web defaults and app images.

## Deferred decisions

- Build a central load/footprint harness only if systematic measurements are needed; retain each service's measurement context.
- Revisit tracing/Tempo/OTLP together with an explicit memory budget and requirement.
- Reconsider shared account entities/schema only when their lifecycle stabilizes and actual duplication warrants extraction.
  Runtime identity/web/testkit already live in shared-java-libs; builds/catalogs remain independent under the shared build standard.
