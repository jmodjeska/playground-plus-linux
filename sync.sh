#!/usr/bin/env bash
# Sync the local PG+ source tree into work/ for the container build.
# Preserves the container's generated build state (Linux Makefile,
# autoconfig.h, .depend, object files, etc.) by excluding host-specific
# tracked files plus everything the project's .gitignore lists.
#
# Override the source location with PGPLUS_SOURCE if needed.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${PGPLUS_SOURCE:-$HOME/Code/playground-plus}"
DEST="$HERE/work"

if [[ ! -d "$SRC" ]]; then
    echo "error: source directory not found: $SRC" >&2
    echo "       set PGPLUS_SOURCE to override" >&2
    exit 1
fi

mkdir -p "$DEST"

# Tracked files that are host-specific or operator-customized — must
# not overwrite the container's own copies.
HOST_SPECIFIC=(
    'src/Makefile'
    'soft/config.msg'
)

EXCLUDES=( --exclude='.git/' --exclude='.DS_Store' )
for f in "${HOST_SPECIFIC[@]}"; do
    EXCLUDES+=( --exclude="/$f" )
done

# `--delete` is intentionally NOT used: rsync's dir-merge filter doesn't
# reliably protect-from-delete excluded files, which would otherwise wipe
# the container's generated state (autoconfig.h, .depend, .o files, etc.)
# on every sync. Source-side deletions/renames don't propagate; that's
# a tolerable trade-off for our edit-and-build iteration workflow.
rsync -a \
    --filter='dir-merge,- .gitignore' \
    "${EXCLUDES[@]}" \
    "$SRC/" "$DEST/"

# On first sync, drop in starting versions of host-specific tracked
# files. Prefer defaults/<basename> when present (user-editable
# templates); otherwise fall back to HEAD. Subsequent syncs leave the
# container's customized copies alone.
for f in "${HOST_SPECIFIC[@]}"; do
    if [[ ! -f "$DEST/$f" ]]; then
        mkdir -p "$DEST/$(dirname "$f")"
        local_default="$HERE/defaults/$(basename "$f")"
        if [[ -f "$local_default" ]]; then
            cp "$local_default" "$DEST/$f"
            echo "  installed $f from defaults/"
        else
            git -C "$SRC" show "HEAD:$f" > "$DEST/$f"
            echo "  installed $f from HEAD"
        fi
    fi
done

echo "synced $SRC/ -> $DEST/"
