# Run:ai job submission demo

How to submit a batch job to the PAIS dev cluster from your own machine, with the
`runai` CLI and with the Run:ai REST API.

There are two example jobs. Each one prints a message, sleeps for a random 10 to 40
seconds and exits. Replace the image and command with your real workload.

| File | Resources |
| --- | --- |
| [`jobs/cpu-job.json`](jobs/cpu-job.json) | 1 CPU, 2 GB memory, no GPU |
| [`jobs/gpu-fraction-job.json`](jobs/gpu-fraction-job.json) | 2 CPU, 4 GB memory, 0.1 of a GPU (also prints the GPU it sees with `nvidia-smi`) |

Each job is a standard Kubernetes `batch/v1` Job manifest. The CLI and the REST API submit
the same file. The manifests are JSON so the REST API can send them without conversion. The
CLI accepts JSON as well as YAML.

## Prerequisites

- An account on the PAIS dev Run:ai tenant, <https://auckland.runai.dev.pais.auckland.ac.nz>,
  with access to at least one project.
- The `runai` CLI, on your `PATH`:
  1. Log in to <https://auckland.runai.dev.pais.auckland.ac.nz>.
  2. Click the **Help (?)** icon in the top right corner and choose
     **Researcher Command Line Interface**.
  3. Choose the cluster and your operating system, then run the installer command it shows
     (Windows: download the binary).
  4. Check with `runai version`.
- `bash`, `curl` and `jq` (Linux or macOS; on Windows use WSL).

## Setup

Clone this repo, then run:

```bash
./setup.sh
```

This points the CLI at the dev cluster (the URL is set in [`env.sh`](env.sh)), logs you in
through your browser and lists the projects you can use. If you're on a machine without a
browser, run `./setup.sh remote-browser` instead.

The CLI config and login are kept in `.runai/` inside this repo, not in `~/.runai`, so the
demo always talks to the dev cluster whatever your global CLI config points at. To run
`runai` commands by hand against the same cluster, source the environment first in each
terminal:

```bash
. ./env.sh
```

Then set your project:

```bash
export RUNAI_PROJECT=<your project>
```

## Submit with the CLI

```bash
cli/submit.sh jobs/cpu-job.json
cli/submit.sh jobs/gpu-fraction-job.json
```

This runs:

```bash
runai workload submit --file jobs/cpu-job.json --project "$RUNAI_PROJECT" --name-prefix demo-cpu
```

`--name-prefix` adds a random suffix to the manifest's `metadata.name`, so you can submit
the same file many times.

Follow the job (after `. ./env.sh`):

```bash
runai workload list -p "$RUNAI_PROJECT"
runai workload describe <name> -p "$RUNAI_PROJECT"
runai workload logs <name> -p "$RUNAI_PROJECT" --follow
runai workload delete <name> -p "$RUNAI_PROJECT"
```

The jobs also show in the web UI under **Workload manager > Workloads**.

## Submit with the REST API

```bash
api/submit.sh jobs/cpu-job.json
api/submit.sh jobs/gpu-fraction-job.json
```

The script does three things with `curl`:

1. **Gets a token.** `runai auth get-token -o plaintext` prints a short-lived access token
   for the user you logged in as. Every call sends it as `Authorization: Bearer <token>`.
2. **Looks up the project ID.** The submit call needs the ID, not the name:

   ```bash
   curl -G "$RUNAI_URL/api/v1/org-unit/projects" \
     -H "Authorization: Bearer $TOKEN" \
     --data-urlencode "filterBy=name==$RUNAI_PROJECT"
   ```

3. **Submits the manifest** with Run:ai metadata around it:

   ```bash
   curl -X POST "$RUNAI_URL/api/v2/workloads" \
     -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
     -d '{
       "metadata": {"name": "demo-cpu", "useGivenNameAsPrefix": true, "projectId": "<id>"},
       "manifest": { ...contents of jobs/cpu-job.json... }
     }'
   ```

It then polls `GET $RUNAI_URL/api/v1/workloads/<id>` and prints the workload's `phase`
until it is `Completed` or `Failed`. Read the logs with the CLI as above.

This is the same request `runai workload submit` makes.

### Without the runai CLI

For unattended use (for example from a scheduled job), or to use the API without the CLI,
create an access key in the web UI (user settings, **Access keys**) and exchange it for a
token instead of using `runai auth get-token`:

```bash
curl -X POST "$RUNAI_URL/api/v1/token" -H "Content-Type: application/json" \
  -d '{"grantType": "client_credentials", "clientID": "<id>", "clientSecret": "<secret>"}'
```

The token is in the `accessToken` field of the response.

To do this in `api/submit.sh`, comment out the `runai auth get-token` line, uncomment the
`curl` lines below it and set the key in your environment:

```bash
export RUNAI_CLIENT_ID=<id>
export RUNAI_CLIENT_SECRET=<secret>
```

Don't write the key into the script or any other file in the repo, where it could be
committed by mistake.

With an access key you don't need the runai CLI at all: skip installing it and skip
`./setup.sh`. You still need `curl` and `jq`, and `RUNAI_PROJECT` set as in [Setup](#setup).
Without the CLI, read a job's logs in the web UI (**Workload manager > Workloads**, select
the job, **Logs**).

## Adapting the examples

- **Image and command:** change `image` and `command`. The job runs as your own user ID, set
  by the cluster, so the image must work without root. Do not set `runAsUser` or `runAsGroup`;
  the cluster rejects jobs that do.
- **CPU and memory:** change `resources.requests` and `resources.limits`. Keep them equal.
- **GPU:** the `gpu-fraction` annotation on the pod template sets the share of one GPU
  (`"0.1"` is a tenth of the card's memory). The GPU job also needs `runtimeClassName: nvidia`.
- **Name:** `metadata.name` is the prefix of every submitted job's name.

## Switching cluster

The cluster URL is set only in [`env.sh`](env.sh) (`RUNAI_URL`). To use another cluster,
change it and run `./setup.sh` again.
