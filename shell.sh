#!/usr/bin/env bash
# Interactive shell in the linux container, with work/ mounted at
# /pgplus. Useful for poking at build state, running ad-hoc commands,
# or kicking off a build manually.
#
# Set PLATFORM=linux/amd64 to run under x86_64 emulation.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PLATFORM_ARG=""
if [[ -n "${PLATFORM:-}" ]]; then
    PLATFORM_ARG="--platform=$PLATFORM"
fi

if ! docker info >/dev/null 2>&1; then
    echo "error: docker daemon not reachable." >&2
    exit 1
fi

docker run --rm -it $PLATFORM_ARG \
    -v "$HERE/work:/pgplus" \
    -w /pgplus \
    pgplus-linux \
    bash
