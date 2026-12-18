# Runbooks

| Runbook | Use it to |
|---|---|
| [infrastructure.md](infrastructure.md) | understand how the pieces fit and operate the whole platform (local today, VPS later) |
| [new-repository.md](https://github.com/javanix-portal/internal-ci/blob/main/docs/new-repository.md) | (moved to `internal-ci`) create a repository from the template `internal-template` (`scripts/new-repo.sh`) |
| [add-an-application.md](add-an-application.md) | give a new app its namespace, database, secrets, NetworkPolicies and Helm release |
| [app-ci.md](https://github.com/javanix-portal/internal-ci/blob/main/docs/app-ci.md) | adopt or change the reusable CI workflow of the apps (`app-ci.yml`, inputs, order of pushing, first-run checklist) |
| [release.md](release.md) | release any product with the Release button of its repository: the next version, the tags, what the merge starts |


- [Local application development](local-development.md): host backend, environment, database forward/reset and full local image.
- [Application deployment](deploy-application.md): common install/check/rollback procedure.
- [Database recovery](database-recovery.md): recovery prerequisites and shared validation checklist; production recovery remains unimplemented.
- [Observability](observability-stack.md): collection, queries and deployment status.
