#!/usr/bin/env bash
# Submit a job manifest with the Run:ai REST API, then poll it until it finishes.
# Usage: RUNAI_PROJECT=<project> api/submit.sh jobs/cpu-job.json
set -euo pipefail
. "$(dirname "$0")/../env.sh"

: "${RUNAI_PROJECT:?set RUNAI_PROJECT to your Run:ai project name}"
JOB_FILE=${1:?usage: $0 <job manifest>}

# A short-lived access token for the user logged in with `runai login` (see setup.sh).
TOKEN=$(runai auth get-token -o plaintext)
# Or, without the runai CLI: a token from an access key created in the web UI
# (user settings, Access keys), with RUNAI_CLIENT_ID and RUNAI_CLIENT_SECRET set.
# TOKEN=$(curl -fsS -X POST "$RUNAI_URL/api/v1/token" -H "Content-Type: application/json" \
#   -d "{\"grantType\": \"client_credentials\", \"clientID\": \"$RUNAI_CLIENT_ID\", \"clientSecret\": \"$RUNAI_CLIENT_SECRET\"}" | jq -r .accessToken)

api() {
  curl -fsS -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" "$@"
}

PROJECT_ID=$(api -G "$RUNAI_URL/api/v1/org-unit/projects" \
  --data-urlencode "filterBy=name==$RUNAI_PROJECT" | jq -r '.projects[0].id')
echo "project $RUNAI_PROJECT has id $PROJECT_ID"

# The request body is the manifest plus Run:ai metadata. metadata.name from the manifest
# is used as a prefix, so every submission gets a unique name.
BODY=$(jq --arg project "$PROJECT_ID" '{
  metadata: {name: .metadata.name, useGivenNameAsPrefix: true, projectId: $project},
  manifest: .
}' "$JOB_FILE")

WORKLOAD=$(api -X POST "$RUNAI_URL/api/v2/workloads" -d "$BODY")
WORKLOAD_ID=$(jq -r .metadata.id <<<"$WORKLOAD")
echo "submitted $(jq -r .metadata.name <<<"$WORKLOAD") (id $WORKLOAD_ID)"

while true; do
  PHASE=$(api "$RUNAI_URL/api/v1/workloads/$WORKLOAD_ID" | jq -r .phase)
  echo "$(date +%T) $PHASE"
  case $PHASE in
    Completed|Failed) break ;;
  esac
  sleep 5
done
