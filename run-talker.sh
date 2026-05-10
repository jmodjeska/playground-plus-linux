#!/usr/bin/env bash
# Run the talker inside the linux container with port 8050 mapped to
# the host so you can telnet from macOS to localhost:8050.
#
# Pre-creates the runtime data directories the talker expects (player
# hashes, notes, news subdirs, etc.) — these are gitignored project-
# wide and not synced, so a freshly-bootstrapped work/ won't have them.
# After this runs once they persist.
#
# Intercom (port 8049) is intentionally NOT mapped: keeps it hidden
# from the host. Note this only restricts inbound; if you want to
# block the talker from phoning out to peer talkers, ensure
# soft/config.msg has no intercom peer list.
#
# Set DEBUG=1 to launch the talker under gdb so segfaults produce a
# live backtrace instead of bouncing through the in-process anti-crash
# handler. Useful for diagnosing crashes without relying on core dumps
# (which OrbStack's host kernel discards).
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

if [[ ! -x "$HERE/work/bin/talker" ]]; then
    echo "error: work/bin/talker not found. Run ./build.sh first." >&2
    exit 1
fi

# If IDENT was enabled at config time, the talker forks bin/ident_server
# during init_socket() and waits forever for a connect message if the
# binary is missing. Catch that here with a clear error.
if grep -q '^#define IDENT' "$HERE/work/src/include/autoconfig.h" 2>/dev/null; then
    if [[ ! -x "$HERE/work/bin/ident_server" ]]; then
        echo "error: IDENT is enabled in autoconfig.h but work/bin/ident_server" >&2
        echo "       is missing. Talker will hang on boot waiting for it." >&2
        echo "       Run ./build.sh install (or ./build.sh with the new default)" >&2
        echo "       to build all four binaries." >&2
        exit 1
    fi
fi

LAUNCH='./talker'
if [[ "${DEBUG:-}" == "1" ]]; then
    # Run under gdb. When the talker segfaults, gdb stops at the fault
    # and we can inspect with `bt full` etc. `set pagination off` keeps
    # large bt output from blocking. `set print pretty on` makes struct
    # dumps readable. `handle SIGUSR1/SIGUSR2 nostop noprint pass` lets
    # the talker'"'"'s own signal handlers run normally.
    LAUNCH='gdb -ex "set pagination off" \
                -ex "set print pretty on" \
                -ex "handle SIGUSR1 nostop noprint pass" \
                -ex "handle SIGUSR2 nostop noprint pass" \
                -ex "handle SIGPIPE nostop noprint pass" \
                -ex "run" \
                ./talker'
fi

docker run --rm -it --init $PLATFORM_ARG \
    --ulimit core=-1 --cap-add=SYS_PTRACE \
    -v "$HERE/work:/pgplus" \
    -p 8050:8050 \
    -w /pgplus \
    pgplus-linux \
    bash -c "
        ulimit -c unlimited
        cd files
        # If any of these names exist as regular files (e.g. stale state
        # from an old format), remove them so mkdir -p succeeds.
        for d in players notes items rooms defrag; do
            [ -f \"\$d\" ] && rm \"\$d\"
        done
        mkdir -p players notes items rooms defrag \\
                 news/main news/sus news/admin news/flames news/songs news/humor
        cd /pgplus
        # Talker writes to logs/<name>, logs/scripts/, logs/emergency/
        # and to junk/rebooting/_sysinfo on reboot. These dirs are
        # gitignored or otherwise not synced, so create them fresh.
        mkdir -p logs logs/scripts logs/emergency junk/rebooting
        cd /pgplus/bin
        $LAUNCH
        echo
        echo \"=== talker exited (\$?). container is now idle; press Enter to exit ===\"
        read _
    "
