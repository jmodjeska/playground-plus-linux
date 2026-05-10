#!/usr/bin/env bash
# One-time bootstrap: build the docker image, sync source, and run an
# interactive `make install` inside the container so configuration
# (autoconfig.h, generated Makefile, .depend, etc.) gets created and
# persisted in work/. Re-run this only if you want to start over from
# a fresh container configuration; for normal day-to-day use, run
# ./sync.sh && ./build.sh instead.
#
# Set PLATFORM=linux/amd64 to build/run for x86_64 (slower on Apple
# Silicon via emulation but matches the README's deploy target).

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLATFORM_ARG=""
if [[ -n "${PLATFORM:-}" ]]; then
    PLATFORM_ARG="--platform=$PLATFORM"
fi

if ! docker info >/dev/null 2>&1; then
    echo "error: docker daemon not reachable. Start OrbStack/Docker Desktop/colima first." >&2
    exit 1
fi

echo "==> building image (pgplus-linux)..."
docker build $PLATFORM_ARG -t pgplus-linux "$HERE"

echo "==> syncing source from local working tree..."
"$HERE/sync.sh"

echo "==> running interactive 'make install' inside container..."
echo "    (answer the configuration prompts to bootstrap)"
docker run --rm -it $PLATFORM_ARG \
    -v "$HERE/work:/pgplus" \
    -w /pgplus/src \
    pgplus-linux \
    bash -lc "make install"

cat <<'EOF'

setup complete.

  for incremental builds:    ./sync.sh && ./build.sh
  for an interactive shell:  ./shell.sh

EOF
