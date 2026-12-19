#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -eq 0 ]; then
    echo "Usage: $0 <tag> [tag ...]" >&2
    echo "Example: $0 26.4.1 26.4" >&2
    exit 1
fi

resolve_version() {
    local tag="$1"
    local candidate="${tag#v}"

    if [ -d "version/${candidate}" ]; then
        echo "${candidate}"
        return 0
    fi

    if [[ "${candidate}" =~ ^(.+)-[0-9]{2}\.[0-9]{2}\.[0-9]{2}$ ]] && [ -d "version/${BASH_REMATCH[1]}" ]; then
        echo "${BASH_REMATCH[1]}"
        return 0
    fi

    return 1
}

for TAG in "$@"; do
    if ! VERSION="$(resolve_version "$TAG")"; then
        echo "Error: tag '${TAG}' does not match a folder under version/." >&2
        echo "Available versions:" >&2
        find version -mindepth 1 -maxdepth 1 -type d -printf '  %f\n' | sort >&2
        exit 1
    fi

    if git rev-parse -q --verify "refs/tags/${TAG}" >/dev/null; then
        echo "Error: tag '${TAG}' already exists." >&2
        exit 1
    fi

    git tag "$TAG"
    echo "Created tag ${TAG} (builds version ${VERSION})"
done
