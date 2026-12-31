#!/usr/bin/env bash
# Explicitly opted-in disposable Linux CI job only. Never used by the launcher.
set -euo pipefail
test "${GITHUB_ACTIONS:-}" = true
work=$(mktemp -d)
export HOME="$work" OLLAMA_MODELS="$work/models" OLLAMA_NO_CLOUD=1 OLLAMA_HOST=127.0.0.1:11434
curl -fsSL --retry 2 https://github.com/ollama/ollama/releases/download/v0.40.26/ollama-linux-amd64.tar.zst -o "$work/ollama.tar.zst"
echo "af4d3fd9162092b20626fcf1c28903d45fffe4b32a58a10343121467122a802d  $work/ollama.tar.zst" | sha256sum -c
tar --zstd --exclude='lib/ollama/cuda*' --exclude='lib/ollama/vulkan*' -C "$work" -xf "$work/ollama.tar.zst"
python3 scripts/ai-fixture.py "$OLLAMA_MODELS"
sudo unshare --net -- bash -ec '
  ip link set lo up
  exec runuser -u "$1" -- bash scripts/offline-test.sh "$2"
' _ "$(id -un)" "$work"
