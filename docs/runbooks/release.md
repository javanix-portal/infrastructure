# Release and install order

The [Release button guide](https://github.com/javanix-portal/internal-ci/blob/main/docs/release.md) owns changelog/version/tag/GitHub Release mechanics.
[Dependency updates](https://github.com/javanix-portal/internal-ci/blob/main/docs/dependencies.md) owns the library/chart/widgets fan-out to consumers.
Do not repeat or replace those workflows with manual tags, package commands or moving image tags.

1. Release changed shared components from their producing repository and wait for successful artifact publication.
2. Review/merge the generated dependency update in each affected app; run that app's CI.
3. Release the app through its Release button. Images/charts share the tag version; only releases publish them.
4. Install that immutable version using [application deployment](deploy-application.md), then its app-specific checks.

Platform components are applied with scripts/install.sh <env>; local working-tree builds use scripts/local/redeploy.sh <app>.
Production rollout/provisioning remains in [TODO](../../TODO.md). Artifact access/hosting details belong to the producer's publishing guide.
