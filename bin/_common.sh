# Shared setup for the ./bin/* scripts. Source — don't execute.
#
# Auto-detects host UID/GID and the docker socket GID so the sandbox user
# matches host file ownership on the /workspace bind-mount and can read the
# mounted docker socket. Override by exporting any of CLAUDE_UID, CLAUDE_GID,
# or DOCKER_GID before invoking the wrapping script.
#
# Exposes:
#   $repo_root      absolute path to the repo (current dir after sourcing)
#   ${COMPOSE[@]}   docker compose invocation, ready for `"${COMPOSE[@]}" run …`

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

export CLAUDE_UID="${CLAUDE_UID:-$(id -u)}"
export CLAUDE_GID="${CLAUDE_GID:-$(id -g)}"
export DOCKER_GID="${DOCKER_GID:-$(stat -c %g /var/run/docker.sock 2>/dev/null || echo 999)}"

COMPOSE=(docker compose -f docker-compose.claude.yml)
