# playground-plus-linux

A Docker-based Linux build and run environment for [Playground Plus](https://github.com/playground-plus/playground-plus), the classic talker. This lets you build and run PG+ on macOS (or any Docker-capable host) without needing a native Linux toolchain. This makes it simple to build, tear-down, and reset state for easy testing and iteration.

The container provides GCC 13.x on Ubuntu 24.04. Source code is synced from your local PG+ checkout into a `work/` directory that's bind-mounted into the container, so edits happen on the host and builds happen in Linux.

## Prerequisites

- **Docker** (via [OrbStack](https://orbstack.dev/), Docker Desktop, colima, etc.)
- **A local [Playground Plus](https://github.com/playground-plus/playground-plus) checkout** at `../playground-plus` (sibling directory). Override with `PGPLUS_SOURCE=/path/to/playground-plus` if yours is elsewhere.
- **Pfiles** in your `../playground-plus` will make things easier, but aren't strictly required.

## Quick start

```bash
# 1. Clone both repos side by side
git clone https://github.com/playground-plus/playground-plus.git
git clone https://github.com/jmodjeska/playground-plus-linux.git
cd playground-plus-linux

# 2. Configure your talker
cp defaults/config.msg.example defaults/config.msg
#    Edit defaults/config.msg — set your talker name, admin names,
#    and HC password at minimum. Or copy over an existing config.msg.

# 3. Bootstrap (build Docker image, sync source, run make install)
./auto-setup.sh        # non-interactive, takes all Configure defaults
# — or —
./setup.sh             # interactive, lets you choose feature flags

# 4. Build
./build.sh

# 5. Run
./run-talker.sh
# Then: telnet localhost 8050
```

## Configuration

### defaults/config.msg (skip if you already have one)

This is the talker's runtime configuration — name, port, admin accounts, passwords, staff titles, channel tags, and dozens of behavioral flags. It gets installed into `work/soft/config.msg` on first sync.

Copy the example and edit it before running setup:

```bash
cp defaults/config.msg.example defaults/config.msg
```

At minimum, set these values:

| Field | Description |
|-------|-------------|
| `talker_name` | Your talker's display name |
| `talker_email` | Admin contact email |
| `hcadmins` | Space-separated list of hard-coded admin character names |
| `hc_passwd` | Password for HC admin login (used when no player file exists for the admin name) |
| `port` | Listening port (default 8050) |

This file is gitignored. Don't commit it — it contains your admin password.

### defaults/config

Build-time feature flags (intercom, anti-crash, robots, etc.) used by the Configure script during `auto-setup.sh`. The defaults are sensible for most setups. See `work/src/configure/Configure.help` after first sync for descriptions of each option. Build with `make config` in PG+ or edit manually.

## Scripts

| Script | Purpose |
|--------|---------|
| `auto-setup.sh` | One-time bootstrap: builds the Docker image, syncs source, and runs `make install` non-interactively (accepts all Configure defaults) |
| `setup.sh` | Same as above but interactive — lets you walk through the Configure menu to choose feature flags |
| `sync.sh` | Copies source from your PG+ checkout into `work/`, preserving container-specific build state |
| `build.sh` | Runs `make install` inside the container (builds all four binaries: talker, angel, ident_server, intercom) |
| `run-talker.sh` | Starts the talker in the container with port 8050 mapped to the host |
| `shell.sh` | Opens an interactive bash shell inside the container for debugging |

### build.sh targets

```bash
./build.sh               # make install (all four binaries — the default)
./build.sh quick          # talker only (faster, but other binaries must exist)
./build.sh clean          # remove object files
```

## Day-to-day workflow

After the initial setup, the typical edit-build-test cycle is:

```bash
# Edit source in ../playground-plus
./sync.sh                # mirror changes into work/
./build.sh               # rebuild
./run-talker.sh          # run and test via telnet localhost:8050
```

It's safe to wipe out the `work/` directory between builds if you want to ensure a pristine test.

## Player files

If you have existing player files (pfiles) from a running talker, place them in `../playground-plus/files/players/` before syncing. They'll be copied into `work/files/players/` and loaded on boot.

## Environment variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PGPLUS_SOURCE` | `../playground-plus` | Path to your PG+ source checkout |
| `PLATFORM` | _(native)_ | Set to `linux/amd64` to force x86_64 emulation (slower on Apple Silicon, but matches the upstream deploy target) |
| `DEBUG` | _(unset)_ | Set to `1` to launch the talker under gdb in `run-talker.sh` |

## Project structure

```
playground-plus-linux/
  Dockerfile              # Ubuntu 24.04 build environment
  auto-setup.sh           # non-interactive bootstrap
  setup.sh                # interactive bootstrap
  sync.sh                 # sync source from PG+ checkout
  build.sh                # compile inside container
  run-talker.sh           # run the talker with port mapping
  shell.sh                # interactive container shell
  defaults/
    config                # build-time feature flags
    config.msg.example    # template for runtime config (copy to config.msg)
  work/                   # (gitignored) synced source + build artifacts
```
