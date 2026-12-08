#!/usr/bin/env bash
# Create a repository of the organization with the baseline: CODEOWNERS, Dependabot, gitleaks (templates/new-repo).
#   scripts/new-repo.sh <name> [--public]       private by default; needs an authenticated gh
set -euo pipefail
NAME=${1:?usage: new-repo.sh <name> [--public]}
VIS=${2:---private}
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
gh repo create "javanix-portal/$NAME" "$VIS" --add-readme
git -C "$WORK" clone --quiet "https://github.com/javanix-portal/$NAME.git" "$WORK/$NAME"
cd "$WORK/$NAME"
cp -R "$HERE/templates/new-repo/.github" .
git add -A
git commit --quiet -m "chore: org baseline (CODEOWNERS, Dependabot, shared gitleaks workflow)"
git push --quiet origin HEAD
echo "created https://github.com/javanix-portal/$NAME (clone: $WORK/$NAME); add the project's ecosystems to .github/dependabot.yml"
