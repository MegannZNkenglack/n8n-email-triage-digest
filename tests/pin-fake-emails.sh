#!/usr/bin/env bash
# Pins the fake emails in tests/fake-emails.json onto workflow 1's "New inbox mail" trigger,
# so you can test the classifier without touching real mail. Re-imports workflow 1.
#
# Run from the project folder:   N8N_PROJECT_ID=<id> bash tests/pin-fake-emails.sh
# Remove the pins:   bash tests/pin-fake-emails.sh --unpin
#
# Close or reload the workflow tab in n8n afterwards so the editor doesn't save an old copy over it.
set -euo pipefail
cd "$(dirname "$0")/.."

# Your n8n project id: open your Personal project in the editor, it is the part of the URL after /projects/
PROJECT_ID="${N8N_PROJECT_ID:?set N8N_PROJECT_ID first}"

docker cp workflows/1-classify-inbox.json n8n:/tmp/wf.json
docker cp tests/fake-emails.json n8n:/tmp/fake.json
docker exec -e MODE="${1:-}" n8n node -e '
const fs = require("fs");
const wf = JSON.parse(fs.readFileSync("/tmp/wf.json"));
if (process.env.MODE === "--unpin") {
  wf.pinData = {};
  console.log("Removing pinned test emails");
} else {
  const fakes = JSON.parse(fs.readFileSync("/tmp/fake.json"));
  wf.pinData = { "New inbox mail": fakes.map((f) => ({ json: f.email })) };
  console.log("Pinning " + fakes.length + " fake emails");
}
fs.writeFileSync("/tmp/wf.json", JSON.stringify(wf));'
docker exec n8n n8n import:workflow --input=/tmp/wf.json --projectId="$PROJECT_ID" 2>&1 | tail -n 1
docker exec n8n rm -f /tmp/wf.json /tmp/fake.json
