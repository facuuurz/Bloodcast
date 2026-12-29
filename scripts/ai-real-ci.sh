#!/usr/bin/env bash
# Explicitly opted-in disposable Linux CI job only. Never used by the launcher.
set -euo pipefail
test "${GITHUB_ACTIONS:-}" = true
work=$(mktemp -d)
export HOME="$work" OLLAMA_MODELS="$work/models" OLLAMA_NO_CLOUD=1 OLLAMA_HOST=127.0.0.1:11434
curl -fsSL --retry 2 https://github.com/ollama/ollama/releases/download/v0.40.26/ollama-linux-amd64.tar.zst -o "$work/ollama.tar.zst"
echo "af4d3fd9162092b20626fcf1c28903d45fffe4b32a58a10343121467122a802d  $work/ollama.tar.zst" | sha256sum -c
tar --zstd --exclude='lib/ollama/cuda*' --exclude='lib/ollama/vulkan*' -C "$work" -xf "$work/ollama.tar.zst"
"$work/bin/ollama" serve >"$work/service.log" 2>&1 &
service=$!
trap 'kill "$service" 2>/dev/null || true' EXIT
curl -fsS --retry 10 --retry-connrefused --retry-delay 1 http://127.0.0.1:11434/api/version
kill -0 "$service"
"$work/bin/ollama" pull qwen3:0.6b
echo "7df6b6e09427a769808717c0a93cadc4ae99ed4eb8bf5ca557c90846becea435  $OLLAMA_MODELS/manifests/registry.ollama.ai/library/qwen3/0.6b" | sha256sum -c
python3 scripts/ai-integration.py ./ai-harness --real
