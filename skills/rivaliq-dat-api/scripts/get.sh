#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "usage: get.sh <path under /dat/v3, with its query>" >&2
    exit 2
fi

headers="$(mktemp)"
trap 'rm -f "${headers}"' EXIT

body="$(curl --silent --show-error --max-time 120 \
    --write-out '\n%{http_code}' \
    --dump-header "${headers}" \
    --header "Authorization: Bearer ${TERMINAL_DATA_ACCESS_TOKEN}" \
    "${RIVALIQ_DAT_API_BASE}/dat/v3${1}")"

echo "HTTP ${body##*$'\n'}"
grep -i '^retry-after:' "${headers}" | tr -d '\r' || true
echo "${body%$'\n'*}"
