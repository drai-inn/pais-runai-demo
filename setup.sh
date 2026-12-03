#!/usr/bin/env bash
# Point the runai CLI at the PAIS dev cluster and log in (opens a browser).
set -euo pipefail
. "$(dirname "$0")/env.sh"

runai config set --cp-url "$RUNAI_URL" --auth-url "$RUNAI_URL"
runai login "$@"
runai whoami
runai project list
