#!/usr/bin/env bash
# DEPRECATED (2026-12-11): every product has the Release button now (internal-ci/docs/release.md); delete this script once an app
# release through the button has worked. Releases one product of the portal: computes the next version and pushes the one thing that starts its release.
#
#   scripts/release.sh <product> <major|minor|patch> [-y] [-n]
#
#   product   idp | rwx | skills | pinmap | ui-widgets   (see "Products" below to add one)
#             The shared libraries and the shared charts are released with the Release button of their own
#             repositories (internal-ci/docs/release.md), not with this script.
#   type      major: X+1.0.0   minor: X.Y+1.0   patch (alias: subminor): X.Y.Z+1
#   -n        dry run: print the plan, change nothing
#   -y        do not ask for confirmation
#
# The current version is the highest plain X.Y.Z tag of the product (portal-lib: the `version` in its Chart.yaml);
# a product without a tag starts from 0.0.0. Prereleases (X.Y.Z-rc.1) are never "current" and are made by hand.
# The changelog of the product must have an entry for the new version (internal-ci/scripts/ci/changelog.sh; the release workflows check
# it again first and create the GitHub Release from it).
# Safety: the product's repository must be clean, on main and equal to origin/main (the release publishes what is on
# origin), and the new tag must not exist anywhere.
#
# Repositories are siblings in one workspace directory (default: the parent of this repository), override with
# WORKSPACE=/path scripts/release.sh ...
set -euo pipefail

# --- Products ------------------------------------------------------------------------------------------------------
# One case branch per product: repo (directory in the workspace), tag prefix, and what the push starts (shown in the plan).
# To add a product, add a branch here and nothing else. The release is an annotated tag <prefix>X.Y.Z pushed to origin; CI builds from the tag.
product_config() {
  case "$1" in
    idp)         repo=service-idp;    prefix='v';             what='image ghcr.io/<owner>/auth-server and the chart ghcr.io/<owner>/charts/auth-server' ;;
    rwx)         repo=service-rwx;    prefix='v';             what='image ghcr.io/<owner>/rwx (and the chart once DV7 exists)' ;;
    skills)      repo=service-skills; prefix='v';             what='image ghcr.io/<owner>/skills and the chart ghcr.io/<owner>/charts/skills' ;;
    pinmap)      repo=service-pinmap; prefix='v';             what='images ghcr.io/<owner>/pinmap and pinmap-tools and the chart ghcr.io/<owner>/charts/pinmap' ;;
    ui-widgets)  repo=ui-widgets;     prefix='v';             what='npm package @javanix-portal/widgets on GitHub Packages (scope = owner of the repository; was @davydov-vyacheslav up to 0.3.1)' ;;
    *) return 1 ;;
  esac
  # the changelog with the entry of a release
  changelog='CHANGELOG.md'
}
PRODUCTS="idp rwx skills pinmap ui-widgets"

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; exit "${1:-2}"; }
die() { echo "error: $*" >&2; exit 1; }

dry=0; yes=0; args=()
for a in "$@"; do
  case "$a" in
    -n|--dry-run) dry=1 ;;
    -y|--yes) yes=1 ;;
    -h|--help) usage 0 ;;
    *) args+=("$a") ;;
  esac
done
[[ ${#args[@]} -eq 2 ]] || usage
product=${args[0]}; type=${args[1]}
[[ "$type" == subminor ]] && type=patch
[[ "$type" == major || "$type" == minor || "$type" == patch ]] || die "type must be major, minor or patch (got '$type')"
product_config "$product" || die "unknown product '$product' (known: $PRODUCTS)"

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
workspace=${WORKSPACE:-"$(dirname "$here")"}
dir="$workspace/$repo"
[[ -d "$dir/.git" ]] || die "repository not found: $dir (set WORKSPACE)"
g() { git -C "$dir" "$@"; }

# --- Safety --------------------------------------------------------------------------------------------------------
[[ "$(g branch --show-current)" == main ]] || die "$repo is not on main"
[[ -z "$(g status --porcelain)" ]] || die "$repo has uncommitted changes"
g fetch --quiet origin main --tags
[[ "$(g rev-parse HEAD)" == "$(g rev-parse origin/main)" ]] || die "$repo main differs from origin/main (push or pull first)"

# --- Current and next version --------------------------------------------------------------------------------------
current=$(g tag -l "${prefix}[0-9]*" | sed "s/^${prefix}//" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' \
  | sort -t. -k1,1n -k2,2n -k3,3n | tail -1 || true)
current=${current:-0.0.0}
IFS=. read -r ma mi pa <<<"$current"
case "$type" in
  major) next="$((ma + 1)).0.0" ;;
  minor) next="$ma.$((mi + 1)).0" ;;
  patch) next="$ma.$mi.$((pa + 1))" ;;
esac
tag="$prefix$next"
[[ -z "$(g tag -l "$tag")" ]] || die "tag $tag already exists locally"
[[ -z "$(g ls-remote --tags origin "refs/tags/$tag")" ]] || die "tag $tag already exists on origin"

# the release is only made for a version the changelog describes
sh "$workspace/internal-ci/scripts/ci/changelog.sh" check "$next" "$dir/$changelog" \
  || die "write the entry for $next in $repo/$changelog (heading '## [$next]'), merge it to main, then release"

# --- Plan ----------------------------------------------------------------------------------------------------------
echo "product:  $product ($repo)"
echo "version:  $current -> $next ($type)"
echo "action:   create the annotated tag $tag on $(g rev-parse --short HEAD) ($(g log -1 --format=%s | cut -c1-60)) and push it"
echo "starts:   $what"
echo "notes:    GitHub Release from the entry of $next in $changelog"
[[ $dry -eq 1 ]] && { echo "(dry run: nothing changed)"; exit 0; }
if [[ $yes -ne 1 ]]; then
  read -r -p "Proceed? [y/N] " answer
  [[ "$answer" == y || "$answer" == Y ]] || die "aborted"
fi

# --- Release -------------------------------------------------------------------------------------------------------
g tag -a "$tag" -m "$product $next"
g push origin "$tag"
echo "done: $product $next"
