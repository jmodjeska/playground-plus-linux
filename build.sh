#!/usr/bin/env bash
# Run a build inside the linux container against the synced source in
# work/. Defaults to `make install` so all four binaries (talker, angel,
# ident_server, intercom) get built and installed to bin/ — the talker
# forks ident_server at startup and hangs forever if bin/ident_server
# is missing, so partial builds are a footgun. Pass an explicit target
# for faster iteration:
#
#   ./build.sh               # make install (all four binaries)
#   ./build.sh quick         # talker only — only safe if other binaries
#                            # are already in bin/ from an earlier build
#   ./build.sh clean         # nuke object files in container
#
# Source is NOT auto-synced — run ./sync.sh first to mirror local edits.
# Set PLATFORM=linux/amd64 to run under x86_64 emulation.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-install}"

PLATFORM_ARG=""
if [[ -n "${PLATFORM:-}" ]]; then
    PLATFORM_ARG="--platform=$PLATFORM"
fi

if ! docker info >/dev/null 2>&1; then
    echo "error: docker daemon not reachable." >&2
    exit 1
fi

if [[ ! -f "$HERE/work/src/include/autoconfig.h" ]]; then
    echo "error: work/ doesn't look configured (no autoconfig.h)." >&2
    echo "       run ./setup.sh first." >&2
    exit 1
fi

docker run --rm $PLATFORM_ARG \
    -v "$HERE/work:/pgplus" \
    -w /pgplus \
    pgplus-linux \
    bash -lc "mkdir -p junk && cd src && make $TARGET"
