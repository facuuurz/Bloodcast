#!/usr/bin/env bash
# Record synthetic inputs only, in an isolated disposable GitHub runner.
set -euo pipefail
test "${GITHUB_ACTIONS:-}" = true
exe=$(realpath "$1")
out=$(realpath -m "$2")
mkdir -p "$out"
work=$(mktemp -d)
export DISPLAY=:96 HOME="$work/user" BLOODCAST_HOME="$work/bloodcast" XDG_RUNTIME_DIR="$work/run" XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data"
export OLLAMA_MODELS="$work/models" OLLAMA_NO_CLOUD=1 OLLAMA_HOST=127.0.0.1:11434 OLLAMA_NUM_PARALLEL=1
mkdir -p "$HOME" "$BLOODCAST_HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME/openbox" "$XDG_DATA_HOME/applications"
chmod 700 "$XDG_RUNTIME_DIR"
app= wm= x= ai= rec=
cleanup() {
  for p in "$rec" "$app" "$wm" "$x" "$ai"; do if [[ -n "$p" ]]; then kill "$p" 2>/dev/null || true; fi; done
}
trap cleanup EXIT
curl -fsSL --retry 2 https://github.com/ollama/ollama/releases/download/v0.40.26/ollama-linux-amd64.tar.zst -o "$work/ollama.tar.zst"
echo "af4d3fd9162092b20626fcf1c28903d45fffe4b32a58a10343121467122a802d  $work/ollama.tar.zst" | sha256sum -c
tar --zstd --exclude='lib/ollama/cuda*' --exclude='lib/ollama/vulkan*' -C "$work" -xf "$work/ollama.tar.zst"
python3 scripts/ai-fixture.py "$OLLAMA_MODELS"
"$work/bin/ollama" serve >"$out/service.log" 2>&1 & ai=$!
curl -fsS --retry 20 --retry-connrefused --retry-delay 1 http://127.0.0.1:11434/api/version
# Warm the pinned model before taking the real UI footage.
curl -fsS http://127.0.0.1:11434/api/chat -H 'Content-Type: application/json' -d '{"model":"qwen3:0.6b","messages":[{"role":"user","content":"Say hello."}],"stream":false,"think":false,"options":{"num_ctx":4096,"num_predict":16,"temperature":0},"keep_alive":"5m"}' > /dev/null
cat > "$BLOODCAST_HOME/settings.json" <<'JSON'
{"theme":"dark","ai":{"enabled":true,"model":"qwen3:0.6b","language":"English","predict":128,"temp":0,"context":4096,"keep":true}}
JSON
sed '/<keybind key="A-space">/,/<\/keybind>/d' /etc/xdg/openbox/rc.xml > "$XDG_CONFIG_HOME/openbox/rc.xml"
Xvfb :96 -screen 0 1440x900x24 -noreset -nolisten tcp >"$out/display.log" 2>&1 & x=$!
sleep 1
openbox >"$out/wm.log" 2>&1 & wm=$!
hsetroot -solid '#09090b'
sleep 1
"$exe" --show >"$out/app.log" 2>&1 & app=$!
sleep 3
window() { xdotool search --onlyvisible --name '^Bloodcast$' 2>/dev/null | head -1; }
shown() { [[ -n "$(window)" ]]; }
where() { eval "$(xdotool getwindowgeometry --shell "$(window)")"; }
shot() { where; import -window root -crop "${WIDTH}x${HEIGHT}+$X+$Y" +repage "$out/$1.png"; }
key() { xdotool key "$@"; sleep .45; }
type_() { xdotool type --delay 30 -- "$1"; sleep .35; }
shown
where; echo "Capture dimensions: $WIDTH x $HEIGHT"
shot home
# Demonstrate real input, review and streamed result.
where
ffmpeg -hide_banner -loglevel error -y -f x11grab -draw_mouse 0 -framerate 30 -video_size "${WIDTH}x${HEIGHT}" -i "$DISPLAY+$X,$Y" -t 8 -an -c:v libx264 -preset ultrafast -crf 19 -pix_fmt yuv420p "$out/translation.mp4" >"$out/record.log" 2>&1 & rec=$!
sleep .4
type_ 'translate to Spanish Good morning'
key Return
shot translate-review
key Return
sleep 4
shot translate-answer
wait "$rec"; rec=
key Return
timeout 3 xclip -o -selection clipboard > "$out/translation.txt"
grep -Eiq 'buen.*d[ií]a' "$out/translation.txt"
if ! shown; then key alt+space; fi
key ctrl+a BackSpace
type_ 'explain print(2+3)'
key Return
shot code-review
key Return
sleep 4
shot code-answer
key Return
timeout 3 xclip -o -selection clipboard > "$out/code.txt"
grep -Eq '5|five' "$out/code.txt"
if ! shown; then key alt+space; fi
key ctrl+a BackSpace
type_ 'summarize We ship Friday. Launch is at noon.'
key Return
shot summary-review
key Return
sleep 4
shot summary-answer
key Return
timeout 3 xclip -o -selection clipboard > "$out/summary.txt"
grep -Eiq 'friday' "$out/summary.txt"
grep -Eiq 'noon|12' "$out/summary.txt"
if ! shown; then key alt+space; fi
key ctrl+a BackSpace
type_ 'Settings'
key Return
key Down Return
shot ai-settings
key Down Return
sleep 2
shot ai-connected
key ctrl+q
echo 'Verified three real local responses.'
