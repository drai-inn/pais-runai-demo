#!/usr/bin/env bash
# Submit a job manifest with the runai CLI.
# Usage: RUNAI_PROJECT=<project> cli/submit.sh jobs/cpu-job.json
set -euo pipefail
. "$(dirname "$0")/../env.sh"

: "${RUNAI_PROJECT:?set RUNAI_PROJECT to your Run:ai project name}"
JOB_FILE=${1:?usage: $0 <job manifest>}
NAME_PREFIX=$(jq -r .metadata.name "$JOB_FILE")

runai workload submit \
  --file "$JOB_FILE" \
  --project "$RUNAI_PROJECT" \
  --name-prefix "$NAME_PREFIX"
