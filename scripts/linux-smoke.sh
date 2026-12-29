#!/usr/bin/env bash
# Runs Bloodcast on a virtual X11 desktop, presses the global shortcut, types and checks what
# happened. Usage: scripts/linux-smoke.sh ./bloodcast
# Works in a new temporary folder each time and deletes nothing. The last line says where the
# pictures are.
set -u
exe=$(realpath "$1")
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d /tmp/bloodcast-smoke.XXXXXX) || exit 2
fake_home="$work/user"
export DISPLAY=:97 BLOODCAST_HOME="$work/home" XDG_RUNTIME_DIR="$work/run" XDG_CONFIG_HOME="$work/config"
mkdir -p "$fake_home/Documents" "$BLOODCAST_HOME" "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME/openbox"
chmod 700 "$XDG_RUNTIME_DIR"
touch "$fake_home/Documents/quarterly report.pdf" "$fake_home/Documents/-rf odd \$(touch pwned).txt"
# Stand-ins that write down how they were started.
mkdir -p "$work/bin" "$work/data/applications"
printf '#!/bin/sh\necho "$1" >> "%s/opened"\n' "$work" > "$work/bin/xdg-open"
printf '#!/bin/sh\necho "$@" >> "%s/launched"\n' "$work" > "$work/bin/fakeapp"
chmod +x "$work/bin/xdg-open" "$work/bin/fakeapp"
printf '[Desktop Entry]\nType=Application\nName=Zebra Paint\nExec=fakeapp --mode "a b; touch pwned" %%U\n' > "$work/data/applications/zebra.desktop"
export PATH="$work/bin:$PATH" XDG_DATA_HOME="$work/data"
cp -r "$root/extensions" "$BLOODCAST_HOME/"
# Openbox gives Alt+Space to its own menu; the check needs it free.
sed '/<keybind key="A-space">/,/<\/keybind>/d' /etc/xdg/openbox/rc.xml > "$XDG_CONFIG_HOME/openbox/rc.xml"

Xvfb :97 -screen 0 1280x800x24 -noreset >/dev/null 2>&1 & x=$!
sleep 1
openbox >/dev/null 2>&1 & wm=$!
hsetroot -solid '#f2f2f2' >/dev/null 2>&1
sleep 1
bad=0
check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi; }
shown() { [ -n "$(xdotool search --onlyvisible --name '^Bloodcast$' 2>/dev/null)" ]; }
window() { xdotool search --onlyvisible --name '^Bloodcast$' 2>/dev/null | head -1; }
# Sets X, Y, WIDTH and HEIGHT.
where() { eval "$(xdotool getwindowgeometry --shell "$(window)")"; }
# Presses at a point of the window, moves by dx dy in steps, and lets go. "hold" keeps it pressed.
drag() {
  where; xdotool mousemove $((X + $1)) $((Y + $2)) mousedown 1; sleep .1
  for _ in 1 2 3 4 5; do xdotool mousemove_relative -- $(($3 / 5)) $(($4 / 5)); sleep .04; done
  [ "${5:-}" = hold ] || { sleep .1; xdotool mouseup 1; sleep .4; }
}
near() { [ $(($1 - $2)) -le 2 ] && [ $(($2 - $1)) -le 2 ]; }
# Brightness, 0 to 255, of one point of the screen.
light() { import -window root -crop "1x1+$1+$2" +repage -colorspace gray -format '%[fx:int(255*u.r+.5)]' info:; }
# The desktop is #f2f2f2. Every corner of the window, 3 points in, has to look like it.
clean() {
  where; local p v
  for p in "$((X + 3)) $((Y + 3))" "$((X + WIDTH - 4)) $((Y + 3))" "$((X + 3)) $((Y + HEIGHT - 4))" "$((X + WIDTH - 4)) $((Y + HEIGHT - 4))" "$((X - 4)) $((Y + 200))" "$((X + 410)) $((Y - 4))"; do
    v=$(light $p); [ "$v" -ge 238 ] || { echo "      point $p has brightness $v"; return 1; }
  done
}
shot() { import -window root "$work/$1.png" 2>/dev/null || true; }
type_() { xdotool type --delay 25 -- "$1"; sleep .5; }
key() { xdotool key "$@"; sleep .5; }
wakes() { awk '/^voluntary/{print $2}' "/proc/$app/status"; }

HOME="$fake_home" "$exe" & app=$!
sleep 3
check "the process is running" "kill -0 $app"
check "it starts hidden" "! shown"
a=$(wakes); sleep 4; b=$(wakes); rate=$(((b - a) / 4))
check "it sleeps when hidden ($rate wakes per second)" "[ $rate -lt 20 ]"
key alt+space; check "Alt+Space opens it" shown; shot 1-home
type_ "2^10"; shot 2-calculator; key Return
check "Enter copies the answer" "[ \"\$(timeout 3 xclip -o -selection clipboard)\" = 1024 ]"
check "copying hides the window" "! shown"
key alt+space; type_ "files"; key Return; sleep 1; type_ "report"; shot 3-files
key Escape; key Escape; key Escape
check "Escape closes the page, the query and the window" "! shown"
printf 'copied elsewhere' | xclip -selection clipboard; sleep 1
check "copies from other programs are recorded" "grep -q 'copied elsewhere' '$BLOODCAST_HOME/clipboard.json'"
"$exe" toggle; sleep .6; check "bloodcast toggle opens the running one" shown
# The mouse. The window is 820 by 544, with the panel 30 points in.
where
xdotool mousemove $((X + 200)) $((Y + 490)) click 1; sleep .4
type_ "2^11"; key Return
check "typing works after clicking an empty part" "[ \"\$(timeout 3 xclip -o -selection clipboard)\" = 2048 ]"
key alt+space; clean; check "no box around the panel without a compositor" "[ $? = 0 ]"
where; x0=$X y0=$Y
drag 600 34 120 60; where; x1=$X y1=$Y; shot 5-moved
check "dragging the head moves it" "near $x1 $((x0 + 120)) && near $y1 $((y0 + 60))"
drag 300 494 -200 -90; where; x2=$X y2=$Y
check "dragging the foot moves it" "near $x2 $((x1 - 200)) && near $y2 $((y1 - 90))"
type_ "zzz"; drag 200 59 -100 0; where
check "dragging in the search field does not" "near $X $x2 && near $Y $y2"
key ctrl+a; type_ "2^12"; key Return
check "typing and selecting work after moving it" "[ \"\$(timeout 3 xclip -o -selection clipboard)\" = 4096 ]"
xev -geometry 60x60+0+0 >/dev/null 2>&1 & other=$!; sleep .6
key alt+space; where
check "it opens where it was left" "near $X $x2 && near $Y $y2"
drag 600 34 50 50 hold; xdotool windowfocus "$(xdotool search --name 'Event Tester' | tail -1)"; sleep .5
check "losing the keyboard while it is dragged does not hide it" shown
xdotool mouseup 1; sleep .5; check "and letting go does" "! shown"; kill "$other"; sleep .3
key alt+space; drag 600 34 -50 -50; where; x2=$X y2=$Y; key Escape
key alt+space; type_ "format json"; key Return; where; xdotool mousemove $((X + 400)) $((Y + 400)) click 1; sleep .4
key BackSpace; key Escape; key Escape
check "Backspace goes back after clicking a page" "! shown"
key alt+space; type_ "zebra"; key Return
check "an application gets its exact arguments" "[ \"\$(cat '$work/launched')\" = '--mode a b; touch pwned' ]"
key alt+space; type_ "files"; key Return; sleep .5; type_ "odd"; key Return
check "a hostile file name opens as one path" "[ \"\$(cat '$work/opened')\" = '$fake_home/Documents/-rf odd \$(touch pwned).txt' ]"
key alt+space; type_ "settings"; key Return; type_ "ctrl+shift+k"; key Return; key Escape; key Escape; key Escape; key ctrl+shift+k
check "a new shortcut works at once" shown
key ctrl+shift+k; key alt+space
check "and the old one is released" "! shown"
key ctrl+shift+k
type_ "running"; key Return; sleep 2.5; shot 4-processes
awk '/VmRSS|RssAnon/{print "info  " $0}' "/proc/$app/status"
key ctrl+q; sleep 1.5; check "Ctrl+Q quits cleanly" "! kill -0 $app 2>/dev/null"
kill "$app" 2>/dev/null
# A second start, with a compositor that draws shadows.
printf 'backend = "xrender";\nshadow = true;\nshadow-radius = 18;\nshadow-opacity = 0.8;\nshadow-offset-x = -18;\nshadow-offset-y = -18;\nfading = false;\n' > "$work/picom.conf"
picom --config "$work/picom.conf" >/dev/null 2>&1 & comp=$!; sleep 1
HOME="$fake_home" "$exe" --show & app=$!; sleep 3; where; shot 6-shadow
check "it opens where it was left after a restart" "near $X $x2 && near $Y $y2"
clean; check "no box around the panel with a compositor" "[ $? = 0 ]"
key ctrl+q; sleep 1; kill "$app" 2>/dev/null
# The display it was on is gone.
printf '{"placed":true,"x":5000,"y":3000}' > "$BLOODCAST_HOME/window.json"
HOME="$fake_home" "$exe" --show & app=$!; sleep 3; where
check "it comes back to the middle when its place is gone" "near $X $x0 && near $Y $y0"
key ctrl+q; sleep 1; kill "$app" "$comp" 2>/dev/null
HOME="$fake_home" "$exe" bench
kill "$wm" "$x" 2>/dev/null
echo "pictures in $work"
exit $bad
