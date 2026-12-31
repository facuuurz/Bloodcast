#!/usr/bin/env bash
# Only loopback is available to the unprivileged Ollama process and test client.
set -euo pipefail
work=$1
export HOME="$work" OLLAMA_MODELS="$work/models" OLLAMA_NO_CLOUD=1 OLLAMA_HOST=127.0.0.1:11434
test "$(ip -o link show | wc -l)" -eq 1
ip link show lo
"$work/bin/ollama" serve >"$work/service.log" 2>&1 &
service=$!
trap 'kill "$service" 2>/dev/null || true' EXIT
curl -fsS --retry 10 --retry-connrefused --retry-delay 1 http://127.0.0.1:11434/api/version
kill -0 "$service"
python3 scripts/ai-integration.py ./ai-harness --real
