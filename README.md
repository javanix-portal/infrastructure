# Portal infrastructure

Local k3d and planned production k3s platform for the portal: shared CloudNativePG, monitoring, environment values
and the static start page. Services, shared libraries/charts, widgets and reusable CI have their own repositories.

Local setup exists; production provisioning, TLS, sealed secrets and production observability remain open in [TODO](TODO.md).
This documentation cleanup adds no deployment verification.

## Quick start (local)

```bash
scripts/local/up.sh               # create/update local platform and deploy IdP
scripts/local/redeploy.sh skills  # build and roll out one sibling service (idp, skills, pinmap, rwx, blog)
scripts/install.sh local          # apply platform values/charts
scripts/local/down.sh             # delete local cluster and its data
```

Requires Docker, k3d, kubectl, Helm and openssl; service checkouts are siblings of this repository.
GitHub login credentials and local lifecycle details: [infrastructure runbook](docs/runbooks/infrastructure.md).

| Path | Purpose |
|---|---|
| [charts/postgres](charts/postgres) | CNPG cluster, app databases/roles and database NetworkPolicy |
| [envs](envs) | Platform values per environment; service values live in each service's deploy/ directory |
| [scripts](scripts) | Platform install and local cluster lifecycle |
| [portal](portal/README.md) | Start page and apps.json hosting |
| [docs](docs/README.md) | Shared contracts, standards, architecture and runbooks |

The [organization overview](https://github.com/javanix-portal) lists repository ownership.
[CI/release tooling](https://github.com/javanix-portal/internal-ci/blob/main/README.md) lives in internal-ci.
Contributor instructions: [CLAUDE.md](CLAUDE.md).

License: GNU AGPL v3 or later; see [LICENSE](LICENSE).
