# Release a product

Every product of the portal is released with the **Release button** of its repository: Actions > `release` > Run workflow, choose the
bump (`patch`, `minor`, `major`) or give an exact version. It opens a pull request that does everything a release changes; merging
it is the release. Nobody types a version number or pushes a tag by hand. The whole guide (how it works, the GitHub App that makes
the pull request and the tag, how to connect a new repository, how internal-ci itself is tagged) is
[internal-ci/docs/release.md](https://github.com/javanix-portal/internal-ci/blob/main/docs/release.md).

## Products

| Product | Repository | What the merge starts |
|---|---|---|
| `idp` | `service-idp` | tag `vX.Y.Z`, then `ci.yml`: image `ghcr.io/<owner>/auth-server:X.Y.Z` and `X.Y`, and the OCI chart `ghcr.io/<owner>/charts/auth-server:X.Y.Z` (the image keeps the name `auth-server`) |
| `rwx` | `service-rwx` | tag `vX.Y.Z`, then `ci.yml` (a caller of `app-ci.yml`): image `ghcr.io/<owner>/rwx:X.Y.Z` and `X.Y` |
| `pinmap` | `service-pinmap` | tag `vX.Y.Z`, then `ci.yml`: images `ghcr.io/<owner>/pinmap:X.Y.Z` and `pinmap-tools:X.Y.Z`, and the chart `ghcr.io/<owner>/charts/pinmap:X.Y.Z` |
| `skills` | `service-skills` | tag `vX.Y.Z`, then `ci.yml`: image `ghcr.io/<owner>/skills:X.Y.Z` and `X.Y`, and the chart `ghcr.io/<owner>/charts/skills:X.Y.Z` |
| `widgets` | `ui-widgets` | tag `vX.Y.Z`, then `publish.yml`: npm package `@javanix-portal/widgets@X.Y.Z` on GitHub Packages |
| `identity`, `web`, `testkit` | `shared-java-libs` | tag `<name>-vX.Y.Z`, then `publish.yml`: the Maven artifact `com.javanix.portal:<name>:X.Y.Z` on its GitHub Pages repository |
| `portal-lib` | `shared-helm-charts` | `publish.yml` pushes the OCI chart `ghcr.io/<owner>/charts/portal-lib:X.Y.Z` and makes the tag `portal-lib-vX.Y.Z` |

## Changelog and GitHub Release

- Write the notes of every change under `## [Unreleased]` of the component's changelog (`CHANGELOG.md` of an app and of `ui-widgets`,
  `<name>/CHANGELOG.md` of a library, `charts/portal-lib/CHANGELOG.md` of the chart). The release pull request turns that section into
  the entry `## [X.Y.Z] (date)`; when it is empty, the entry says no changes were recorded and the release is made anyway.
- The first job of a tag release (`release-guard.yml`, in `internal-ci`) checks that the tag is a version tag on `main` and that its
  changelog entry is not empty, before anything is built or published. The last job (`github-release.yml`) creates the GitHub Release
  `<tag>` from the entry; a prerelease version (`X.Y.Z-rc.1`) becomes a prerelease (made by hand: `git tag -a v0.2.0-rc.1 -m ...`;
  CI publishes it without the `X.Y` tag).
- Every repository calls those workflows (the apps through `app-ci.yml`): a calling job needs `contents: write` for the release.

## How the next version is computed

The current version is the highest plain `X.Y.Z` tag with the component's prefix (`portal-lib`: the number in `Chart.yaml`). Tags of
other components and prereleases are ignored, so the prefix keeps the products that share a repository apart. A component with no
tag starts from `0.0.0`. `major` gives `X+1.0.0`, `minor` `X.Y+1.0`, `patch` `X.Y.Z+1`. Before 1.0, use `minor` for a breaking change.

## Order for a change that crosses products

1. The shared Java libraries and `portal-lib` first (they are independent of each other; an app that moves to a new library version and to the matching `portal-lib` does both in one step), wait for their workflows (Actions tab, package page, the Pages URL).
2. Bump the dependency `version` in `service-idp/deploy/chart/Chart.yaml` and in `service-rwx/deploy/chart/Chart.yaml` (and the other apps), run `helm dependency update`, commit.
3. Then `idp` and `rwx`. `rwx` needs `@javanix-portal/widgets` at the version in `frontend/package.json`, so release `ui-widgets` before bumping it there.

## After the first release of a package

GitHub, your profile or the organization `javanix-portal`, Packages, the package, Package settings: set **visibility to Public**
(a new package is private, and the cluster then fails with `ImagePullBackOff`; the organization must first allow public packages
under Settings, Packages, Package creation). This holds for the npm package `@javanix-portal/widgets` too: GitHub Packages needs a
token even to read a public npm package, but any token works (the job token of any repository, a `read:packages` PAT locally),
and a private package of the organization could not be granted to repositories of another owner. The version a deployment runs is set in the environment's values
(`image.tag: X.Y.Z`). No `sha-<7>` or `edge` image exists: only a release tag pushes an image, so GHCR holds releases only.
