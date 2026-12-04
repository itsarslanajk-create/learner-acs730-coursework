#!/usr/bin/env bash
# boot-to-ready.sh <label> <host> <start-epoch>
# Clock start: the moment the launch command was issued (start-epoch).
# Clock stop:  the first HTTP 200 from http://<host>/.
set -euo pipefail
label=${1:?usage}; host=${2:?usage}; start=${3:?usage}
until curl -fsS -m 2 -o /dev/null "http://${host}/"; do sleep 2; done
echo "clock: launch command issued -> first HTTP 200 from http://${host}/"
echo "${label}: $(( $(date +%s) - start )) seconds"
