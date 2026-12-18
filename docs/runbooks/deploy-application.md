# Deploy or upgrade an application

This is the common install/check/rollback procedure. App runbooks provide names, values, resource measurements,
extra checks and exceptions. Runtime/ownership requirements are in the [platform contract](../contracts/application-platform-v1.md).
Production provisioning/readiness remains tracked in [TODO](../../TODO.md); this procedure is not a deployment claim.

## Prerequisites and release

Confirm the target cluster/context, namespace labels, database/role, matching app Secrets, IdP registration,
production values, DNS/TLS and ingress. Confirm a tested recovery point before a data-changing upgrade.
Use the [Release button](https://github.com/javanix-portal/internal-ci/blob/main/docs/release.md); CI publishes the image/chart with one version.
Use the chart repository emitted by that workflow and verify the image/chart is readable by the cluster.

## Install

```bash
APP=skills
VERSION=X.Y.Z
CHART="oci://ghcr.io/<registry-owner>/charts/<app>"
VALUES=/path/to/production-values.yaml
kubectl config current-context
helm upgrade --install "$APP" "$CHART" --version "$VERSION" \
  --namespace "$APP" -f "$VALUES" --wait --timeout 5m
kubectl -n "$APP" rollout status "deploy/$APP" --timeout=180s
kubectl -n "$APP" get pods
```

These names fit the client apps; IdP uses release/deployment auth-server in namespace idp and its own probes.
Use an app's documented timeout for import-heavy setups. Do not wait for app-owned import Jobs as release gates.
Exact versions are required; do not install moving image tags. Local development uses [redeploy.sh](local-development.md#full-local-image).

## Check

- Inspect the running image/version and startup logs; confirm the intended Flyway state and resource usage.
- Port-forward the client app's management port (8081) and check readiness/liveness. Public /actuator/health must be unavailable.
- Check HTTPS, security/cache headers and that login's redirect_uri uses the expected public HTTPS callback.
- In a browser, sign in, exercise the app-specific write/read path, reload and sign out. Discovery alone does not test GitHub login.
- Confirm app ingress is denied from an unrelated namespace. Verify any app-specific Jobs/PVCs, endpoints or providers.

On failure, inspect kubectl describe pod, logs and previous logs. Typical causes: unreadable image/chart, missing settings,
credential mismatch, missing namespace labels, AOT management setup or memory caps. Shared monitoring operations:
[observability stack](observability-stack.md).

## Rollback

helm rollback does not undo database migrations. Check migration logs and schema compatibility before starting an older image.
If the schema is unchanged, restore the previous Helm revision/image and repeat the checks. If compatibility is not established,
roll forward with a fix or use the [database recovery procedure](database-recovery.md) and its matching app version.
Record the deployed versions and outcome. Change charts/values rather than leaving manual kubectl edits as configuration.
