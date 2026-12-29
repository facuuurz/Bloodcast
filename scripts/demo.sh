#!/usr/bin/env bash
# Plays the demo on an X11 display and records it: every scene drives the real program with the
# keyboard. Needs xdotool, xclip and ffmpeg. Usage: scripts/demo.sh ./bloodcast out.mp4
set -eu
exe=$1 out=$2 size=${SIZE:-1920x1080} fps=${FPS:-30} log=${LOG:-/tmp/bloodcast-scenes.txt}
type_() { local s=$1 i; for ((i = 0; i < ${#s}; i++)); do xdotool type --delay 0 -- "${s:i:1}"; sleep "0.0$((RANDOM % 4 + 4))"; done; }
key() { xdotool key "$@"; }
t0=0
scene() { printf '%s\t%s\n' "$(awk "BEGIN{print $(date +%s.%N) - $t0}")" "$1" >> "$log"; }
clear_() { key ctrl+a BackSpace; sleep .25; }
: > "$log"
"$exe" >/dev/null 2>&1 & app=$!
sleep 3
printf '%s' '{"name":"Bloodcast","native":true,"electron":false,"tools":["json","uuid","regex","http"],"window":{"w":760,"h":484}}' | xclip -selection clipboard
sleep .5
ffmpeg -y -loglevel error -f x11grab -draw_mouse 0 -framerate "$fps" -video_size "$size" -i "$DISPLAY" -c:v libx264 -preset ultrafast -qp 0 "$out" & rec=$!
sleep 1; t0=$(date +%s.%N)

scene "open";       sleep .9; key alt+space; sleep 1.5
scene "apps";       type_ "writer"; sleep 1.6; clear_
scene "calc";       type_ "(1280 + 21%) / 3"; sleep 1.7; clear_
scene "units";      type_ "42 km to mi"; sleep 1.5; clear_
scene "system";     type_ "cpu"; sleep .5; key Return; sleep 4.6; key Escape; sleep .4; clear_
scene "json";       type_ "json"; sleep .5; key Return; sleep 2.4; key Escape; sleep .4; clear_
scene "uuid";       type_ "uuid"; sleep .5; key Return; sleep .9; key Down; sleep .25; key Down; sleep .8; key Return; sleep .9
scene "files";      key alt+space; sleep .7; type_ "files"; sleep .4; key Return; sleep 1.3; type_ "report draft"; sleep .9; key Down; sleep .2; key Down; sleep 1; key Escape; sleep .4; clear_
scene "clipboard";  type_ "clip"; sleep .5; key Return; sleep 1.1; key Down; sleep .5; key ctrl+p; sleep 1.7; key Escape; sleep .4; clear_
scene "extension";  type_ "change"; sleep .6; key Return; sleep .5; type_ "built with blood"; sleep .3; key Return; sleep 2.1; key Escape; sleep .4; clear_
scene "themes";     type_ "settings"; sleep .5; key Return; sleep .7; key Return; sleep 1.2; key Return; sleep 1.4; key Return; sleep .7
scene "close";      key Escape; sleep .3; clear_; key Escape; sleep 1
scene "end"
kill -INT "$rec"; wait "$rec" || true
xdotool key alt+space; sleep .4; xdotool key ctrl+q
