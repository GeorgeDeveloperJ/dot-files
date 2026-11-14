#!/usr/bin/env bash
set -euo pipefail
runtime="${XDG_RUNTIME_DIR:?}/dotfiles-record"
mkdir -p "$runtime"
exec 9>"$runtime/lock"
flock 9
if [[ -f "$runtime/pid" ]]; then
    read -r pid < "$runtime/pid"
    if [[ "$pid" =~ ^[0-9]+$ ]] && [[ $(cat "/proc/$pid/comm" 2>/dev/null) == gpu-screen-reco* ]]; then
        kill -INT "$pid"
        rm -f "$runtime/pid"
        exit 0
    fi
    rm -f "$runtime/pid"
fi
mode="${1:-monitor}"
monitor=$(hyprctl -j monitors | python3 -c 'import json, sys; print(next(m["name"] for m in json.load(sys.stdin) if m.get("focused")))')
args=(-w "$monitor" -f 60 -c mp4)
if [[ "$mode" == region ]]; then
    selection=$(slurp -f '%wx%h+%x+%y') || exit 0
    args=(-w region -region "$selection" -f 60 -c mp4)
elif [[ "$mode" == audio ]]; then
    args+=(-a default_output)
fi
directory="$(xdg-user-dir VIDEOS)/Recordings"
mkdir -p "$directory"
file="$directory/$(date +%Y-%m-%d_%H-%M-%S).mp4"
gpu-screen-recorder "${args[@]}" -o "$file" 9>&- > "$runtime/log" 2>&1 &
pid=$!
echo "$pid" > "$runtime/pid"
flock -u 9
if wait "$pid"; then
    notify-send 'Recording saved' "$file"
else
    notify-send -u critical 'Recording failed' "See $runtime/log"
fi
