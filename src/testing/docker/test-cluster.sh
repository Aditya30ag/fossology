#!/usr/bin/env bash
# SPDX-FileCopyrightText: © Fossology contributors

# SPDX-License-Identifier: GPL-2.0-only

set -o errexit -o nounset -o xtrace

docker compose build
docker compose up -d --wait --wait-timeout 60

readonly HOST="$(docker compose port web 80)"

#### is fossology reachable? --> check title
curl --silent --location "http://${HOST}/repo/" | grep -q "<title>Getting Started with FOSSology</title>"

#### test copyright is running
docker compose exec -T web /usr/local/share/fossology/copyright/agent/copyright -h

#### test whether the scheduler is running, print its logs if it never answers
scheduler_answers() {
  docker compose exec -T scheduler timeout 5 /usr/local/share/fossology/scheduler/agent/fo_cli -S
}
for attempt in {1..10}; do
  scheduler_answers && break
  if [[ "${attempt}" -eq 10 ]]; then
    docker compose ps --all
    docker compose logs --timestamps scheduler
    exit 1
  fi
  sleep 3
done

docker compose down
