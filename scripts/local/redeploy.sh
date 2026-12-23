#!/usr/bin/env bash
# Rebuilds one image, pushes it to the k3d registry and rolls it out. Works from any directory.
#   scripts/local/redeploy.sh idp|rwx|skills|pinmap|blog [--with-tools] [extra helm args...]
#   scripts/local/redeploy.sh <path to a service repo> ...
# A service name is resolved to the sibling repo ../service-<name>. Convention of a service repo:
# deploy/Dockerfile (context = repo root), deploy/chart, deploy/local/values-local.yaml; image, release and
# namespace are named after the service (service-rwx -> rwx). One exception, kept for compatibility: the identity
# provider service-idp deploys the image, chart and release `auth-server` into namespace idp (other apps reach it as
# auth-server.idp.svc.cluster.local); `auth-server` is accepted as an alias of `idp`.
# --with-tools also builds and pushes the service's deploy/tools image (pinmap-tools), which changes rarely.
# Every build gets its own tag: with a fixed tag (dev) the Deployment spec does not change, helm sees
# nothing to do and the running pod keeps the old image.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET=${1:?usage: redeploy.sh idp|rwx|skills|pinmap|blog|<service repo dir> [--with-tools] [extra helm args...]}
shift
WITH_TOOLS=
if [[ "${1:-}" == "--with-tools" ]]; then WITH_TOOLS=1; shift; fi
TAG=dev-$(date +%Y%m%d%H%M%S)

[[ "$TARGET" == auth-server ]] && TARGET=idp

if [[ -d "$TARGET" ]]; then SERVICE_DIR=$(cd "$TARGET" && pwd); else SERVICE_DIR="$ROOT/../service-$TARGET"; fi
[[ -d "$SERVICE_DIR" ]] || { echo "no such service: $TARGET" >&2; exit 1; }
SERVICE_DIR=$(cd "$SERVICE_DIR" && pwd)
NAME=$(basename "$SERVICE_DIR"); NAME=${NAME#service-}
NAMESPACE=$NAME; RELEASE=$NAME; IMAGE=$NAME   # the identity provider is the one exception, see the header
if [[ "$NAME" == idp ]]; then RELEASE=auth-server; IMAGE=auth-server; fi

for f in deploy/Dockerfile deploy/chart deploy/local/values-local.yaml; do
  [[ -e "$SERVICE_DIR/$f" ]] || { echo "missing $SERVICE_DIR/$f" >&2; exit 1; }
done

# Fail before building if the local cluster or the private widgets package cannot be reached.
for tool in docker kubectl helm; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "missing required command: $tool; install it and rerun scripts/local/redeploy.sh $NAME" >&2
    exit 1
  }
done

context=$(kubectl config current-context 2>/dev/null || true)
if [[ "$context" != "k3d-portal" ]]; then
  echo "wrong or unavailable kubectl context: expected k3d-portal, got ${context:-<none>}; start/select the local cluster with scripts/local/up.sh" >&2
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is unavailable; start Docker Desktop (or the configured Docker daemon), then retry" >&2
  exit 1
fi

if ! kubectl get nodes >/dev/null 2>&1; then
  echo "cannot reach the Kubernetes API for context k3d-portal; start the local portal with scripts/local/up.sh, then retry" >&2
  exit 1
fi

if ! kubectl get namespace "$NAMESPACE" >/dev/null 2>&1; then
  echo "namespace '$NAMESPACE' is missing from k3d-portal; run scripts/local/up.sh to create the app namespace and platform resources, then retry" >&2
  exit 1
fi

# The image build installs @javanix-portal/widgets from GitHub Packages. Never print the token; the build consumes it
# as a BuildKit secret. An exported value takes precedence over the optional macOS Keychain entry.
keychain_account=${USER:-}
if [[ -z "${NODE_AUTH_TOKEN:-}" && -n "$keychain_account" ]] && command -v security >/dev/null 2>&1; then
  NODE_AUTH_TOKEN=$(security find-generic-password -a "$keychain_account" -s npm-github-read -w 2>/dev/null || true)
fi
if [[ -z "${NODE_AUTH_TOKEN:-}" ]]; then
  echo "missing GitHub Packages token for @javanix-portal/widgets; export NODE_AUTH_TOKEN with a read:packages token or save it in macOS Keychain as service 'npm-github-read' for the current user, then retry" >&2
  exit 1
fi
export NODE_AUTH_TOKEN

if [[ -n "$WITH_TOOLS" ]]; then
  [[ -f "$SERVICE_DIR/deploy/tools/Dockerfile" ]] || { echo "$NAME has no deploy/tools/Dockerfile" >&2; exit 1; }
  docker build -t "localhost:5001/$NAME-tools:dev" "$SERVICE_DIR/deploy/tools"
  docker push "localhost:5001/$NAME-tools:dev"
fi

# the library chart comes from GHCR; fetch it on a fresh clone (Chart.lock pins the version and digest)
compgen -G "$SERVICE_DIR/deploy/chart/charts/*.tgz" >/dev/null || helm dependency build "$SERVICE_DIR/deploy/chart" >/dev/null

docker build -f "$SERVICE_DIR/deploy/Dockerfile" --secret id=npm_token,env=NODE_AUTH_TOKEN \
  -t "localhost:5001/$IMAGE:$TAG" "$SERVICE_DIR"
docker push "localhost:5001/$IMAGE:$TAG"
helm upgrade --install "$RELEASE" "$SERVICE_DIR/deploy/chart" -n "$NAMESPACE" \
  -f "$SERVICE_DIR/deploy/local/values-local.yaml" --set image.tag="$TAG" --wait --timeout 5m "$@"
echo "deployed $IMAGE:$TAG"
