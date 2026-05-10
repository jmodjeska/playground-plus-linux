#!/usr/bin/env bash
# Non-interactive variant of setup.sh. Drives the same flow but feeds
# canonical answers via stdin: RETURN at every prompt (taking defaults
# throughout the Configure menu), "agree" at the license prompt, and
# "n" at the configure_softmsg edit prompt to skip the editor entirely.
#
# Use this to wipe work/ and re-bootstrap quickly without walking
# through menus. For custom feature-flag choices, use ./setup.sh.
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

# Seed the container's .config from defaults/ if present. Configure
# reads it for prompt defaults, so our piped newlines (which accept
# defaults) end up writing those values into autoconfig.h.
if [[ -f "$HERE/defaults/config" ]]; then
    mkdir -p "$HERE/work/src/configure"
    cp "$HERE/defaults/config" "$HERE/work/src/configure/.config"
    echo "==> seeded work/src/configure/.config from defaults/config"
fi

# Configure reads `read ans </dev/tty` which fails under piped stdin
# with no TTY. Patch it to read from stdin instead. (Re-applied each
# run since sync.sh refreshes the source.)
sed -i.orig 's|read ans </dev/tty|read ans|' "$HERE/work/src/configure/Configure"

echo "==> running 'make install' non-interactively..."

# Pre-touch bin/talker so configure_code skips configure_softmsg
# (which otherwise prompts for an editor and loops infinitely on
# piped input). The real build replaces this placeholder.
#
# Answer sequence on stdin:
#   1 newline    -> first_run welcome ("Press RETURN to continue")
#   "agree"      -> first_run license prompt
#   ~30 newlines -> setup "Makefile installed" RETURN
#                    + Configure menu (~17 bool/int prompts + up to 3
#                      conditional ones) all taking defaults
#                    + setup post-configure_code RETURN
#
# Overprovisioned — extra newlines just sit in the stdin buffer until
# `make install` exits, then are discarded.

{
    printf '\n'
    printf 'agree\n'
    for _ in $(seq 1 30); do printf '\n'; done
} | docker run --rm -i $PLATFORM_ARG \
    -v "$HERE/work:/pgplus" \
    -w /pgplus \
    pgplus-linux \
    bash -lc "
        mkdir -p bin junk
        touch bin/talker
        cd src
        make install
        rm -f /pgplus/bin/talker
    "

cat <<'EOF'

auto-setup complete.

  build:   ./build.sh
  shell:   ./shell.sh
  resync:  ./sync.sh

EOF
