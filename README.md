# Claude Sandbox

A minimal Docker sandbox for running [Claude Code](https://github.com/anthropics/claude-code) with `--dangerously-skip-permissions` against any project on your host.

The CLI gets full permissions **inside the container** so it can edit files, run commands, and drive Docker without prompting — but it is contained: only the project directory and the Docker socket are exposed, and host system files are never reachable.

## Why

`claude --dangerously-skip-permissions` is convenient but, by name, dangerous to run directly on a developer machine. This repo isolates that mode in a throwaway container while still giving Claude what it needs to be useful: the project tree, the Docker socket (so it can bring up your `docker-compose` stack), and host networking (so it can reach `localhost:5432` etc.).

## What's in the sandbox

Built from `Dockerfile.claude` on `python:3.12-slim-bookworm`:

- Node.js 22 + `@anthropic-ai/claude-code`
- Python 3.12 + Poetry 2.3.4
- PostgreSQL 15 client + server binaries (so `pytest-postgresql` can spawn a local cluster matching `postgres:15-alpine`)
- Docker CLI + compose plugin (talking to the host daemon via the bind-mounted socket)
- `git`, `curl`, `make`, `procps`

Runs as a non-root `claude` user whose UID/GID are auto-matched to the host so files written into `/workspace` are owned by you, not root.

## Usage

```bash
./bin/claude                              # interactive session
./bin/claude --help                       # forward --help to claude
./bin/claude --print "summarize the repo" # headless, single-shot
./bin/claude mcp list                     # sub-commands work too
```

All arguments after the script name are forwarded verbatim to the Claude CLI.

### Maintenance scripts

| Script | Purpose |
|---|---|
| `./bin/claude` | Launch Claude in the sandbox (main entry point) |
| `./bin/claude-build` | Build the sandbox image (`--no-cache --pull` to start fresh) |
| `./bin/claude-shell` | Drop into a bash shell inside the sandbox for debugging |
| `./bin/claude-update` | Reinstall `@anthropic-ai/claude-code@latest` in the existing image |
| `./bin/claude-reset` | Wipe the sandbox home volume (login state, poetry venv, npm cache) |

## How isolation works

`docker-compose.claude.yml` mounts:

- `.:/workspace` — the project, read-write
- `/var/run/docker.sock` — so Claude can run `docker compose up -d postgres` etc.
- `claude_home:/home/claude` — named volume that persists CLI auth, poetry venv, and npm cache across `--rm` runs (so login/onboarding only happen once)

`network_mode: host` (Linux only) lets Claude reach services your main compose stack publishes — Postgres on `:5432`, an API on `:8000`, etc. — via `localhost`. Switch to a shared network if you move this to Docker Desktop.

The sandbox user's UID/GID are detected at launch time (`id -u`, `id -g`, plus the docker socket's group) and passed in as build args / supplementary groups so file ownership and socket access work without `chown` dances.

## Auth

Claude Code reads `CLAUDE_CODE_OAUTH_TOKEN` from the environment. Either:

1. Run `./bin/claude` once interactively and complete the login flow — it'll be persisted in the `claude_home` volume.
2. Or set `CLAUDE_CODE_OAUTH_TOKEN` in a `.env` file at the repo root and uncomment the matching line in `docker-compose.claude.yml`.

## Requirements

- Linux host (host networking, socket bind-mount)
- Docker Engine + compose plugin
- The Docker socket readable by your user's group (the scripts auto-detect its GID)

## Files

```
.
├── Dockerfile.claude            # sandbox image definition
├── docker-compose.claude.yml    # bind-mounts, volumes, networking
└── bin/
    ├── claude                   # main entry point
    ├── claude-build             # build image
    ├── claude-shell             # debug shell
    ├── claude-update            # update Claude Code CLI in image
    └── claude-reset             # wipe home volume
```
