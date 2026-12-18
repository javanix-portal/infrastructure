# Contributor instructions

Read [shared documentation](docs/README.md), the [infrastructure runbook](docs/runbooks/infrastructure.md)
and [TODO](TODO.md) before changing platform behaviour. README is the command entry point.

- This repository owns platform charts/values, local scripts and portal/site. App code/charts belong to service repositories.
- Keep environment status in TODO and operational procedures in runbooks; do not copy deployment logs or producer versions here.
- Update docs/architecture/portal-c4.drawio and its PNG exports when containers or platform boundaries change.
- scripts/install.sh installs platform components; scripts/local/redeploy.sh builds a sibling service. Local scripts apply working trees, not a GitHub deployment.
- Preserve script idempotency and database/namespace isolation. App-specific configuration belongs in that application's chart.
- Shared CI/release/new-repository tooling is maintained in [internal-ci](https://github.com/javanix-portal/internal-ci/blob/main/README.md); fix it there rather than copying it.
- Validate changed shell with bash -n, changed charts with Helm lint/template/schema checks, and workflows with the repository's CI checks.
- A manifest/static check is not evidence that a cluster install, GitHub login or production restore was exercised. Record the actual scope of verification.

Shared Claude roles: [product agents](docs/agents.md).
