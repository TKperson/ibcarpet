#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <version>" >&2
    echo "Example: $0 26.4.1" >&2
    exit 1
fi

VERSION="$1"
PROPS_FILE="version/${VERSION}/gradle.properties"

if [ ! -f "$PROPS_FILE" ]; then
    echo "Error: unknown version '${VERSION}'." >&2
    echo "Available versions:" >&2
    find version -mindepth 1 -maxdepth 1 -type d -printf '  %f\n' | sort >&2
    exit 1
fi

BRANCH="$(git symbolic-ref --short HEAD 2>/dev/null || true)"
if [ -z "$BRANCH" ]; then
    echo "Error: cannot create a release from a detached HEAD." >&2
    exit 1
fi

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "Error: tracked files have uncommitted changes. Commit or stash them first." >&2
    exit 1
fi

if ! grep -q '^mod_version=' "$PROPS_FILE"; then
    echo "Error: mod_version is missing from ${PROPS_FILE}." >&2
    exit 1
fi

TAG="${VERSION}-$(date +%y.%m.%d)"
REMOTE="${RELEASE_REMOTE:-origin}"

if grep -qx "mod_version=${TAG}" "$PROPS_FILE"; then
    echo "mod_version is already ${TAG}"
else
    TMP_FILE="$(mktemp)"
    trap 'rm -f "$TMP_FILE"' EXIT
    sed "s/^mod_version=.*/mod_version=${TAG}/" "$PROPS_FILE" > "$TMP_FILE"
    cat "$TMP_FILE" > "$PROPS_FILE"

    git add "$PROPS_FILE"
    git commit -m "chore: release ${TAG}"
fi

if git rev-parse -q --verify "refs/tags/${TAG}" >/dev/null 2>&1; then
    echo "Removing existing local tag ${TAG}"
    git tag -d "$TAG"
fi

if git remote get-url "$REMOTE" >/dev/null 2>&1; then
    if git ls-remote --exit-code --tags "$REMOTE" "refs/tags/${TAG}" >/dev/null 2>&1; then
        echo "Removing existing remote tag ${TAG} from ${REMOTE}"
        git push "$REMOTE" --delete "$TAG"
    fi
else
    echo "Warning: remote '${REMOTE}' not found; skipping remote tag cleanup." >&2
fi

git tag "$TAG"

echo "Created tag ${TAG} for version ${VERSION}"
echo "Push with: git push ${REMOTE} ${BRANCH} ${TAG}"
