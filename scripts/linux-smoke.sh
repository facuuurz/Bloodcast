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

Xvfb :97 -screen 0 1280x800x24 >/dev/null 2>&1 & x=$!
sleep 1
openbox >/dev/null 2>&1 & wm=$!
sleep 1
bad=0
check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi; }
shown() { [ -n "$(xdotool search --onlyvisible --name '^Bloodcast$' 2>/dev/null)" ]; }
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
# The mouse. X11 centres the 820 point window, so these are points inside the panel.
eval "$(xdotool getwindowgeometry --shell "$(xdotool search --onlyvisible --name '^Bloodcast$' | head -1)")"
xdotool mousemove $((X + 200)) $((Y + 490)) click 1; sleep .4
type_ "2^11"; key Return
check "typing works after clicking an empty part" "[ \"\$(timeout 3 xclip -o -selection clipboard)\" = 2048 ]"
key alt+space; type_ "format json"; key Return; xdotool mousemove $((X + 400)) $((Y + 400)) click 1; sleep .4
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
HOME="$fake_home" "$exe" bench
kill "$wm" "$x" 2>/dev/null
echo "pictures in $work"
exit $bad
