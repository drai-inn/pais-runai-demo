# Source this file (`. ./env.sh`) to point the runai CLI at the PAIS dev cluster.
# The CLI keeps its config and login in .runai/ inside this repo, so it never touches
# (or is affected by) a runai config in ~/.runai for another cluster.

RUNAI_URL=https://auckland.runai.dev.pais.auckland.ac.nz

RUNAI_DEMO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)
export RUNAI_CLI_CONFIG_PATH="$RUNAI_DEMO_DIR/.runai"
