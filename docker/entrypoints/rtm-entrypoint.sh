#!/bin/bash
set -e

RTM_PORT=${RTM_PORT:-9000}
RTM_TIMEOUT=${RTM_TIMEOUT:-600}
RTM_DEBUG=${RTM_DEBUG:-0}

if [ -z "$RTM_DEPLOYMENT" ]; then
  echo "[rtm-entrypoint] ERROR: RTM_DEPLOYMENT env var not set"
  exit 1
fi
if [ -z "$RTM_PICKLE" ]; then
  echo "[rtm-entrypoint] ERROR: RTM_PICKLE env var not set"
  exit 1
fi
if [ -z "$RTM_MAPPING" ]; then
  echo "[rtm-entrypoint] ERROR: RTM_MAPPING env var not set"
  exit 1
fi

CMD_ARGS=(
  "--deployment" "$RTM_DEPLOYMENT"
  "--graph"      "$RTM_PICKLE"
  "--mapping"    "$RTM_MAPPING"
  "--port"       "$RTM_PORT"
  "--timeout"    "$RTM_TIMEOUT"
)

if [ "$RTM_DEBUG" = "1" ]; then
  CMD_ARGS+=("-d")
fi

echo "[rtm-entrypoint] Starting RTM: python runrtm.py ${CMD_ARGS[*]}"

echo "" | python runrtm.py "${CMD_ARGS[@]}"
