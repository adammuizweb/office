#!/bin/bash
# o.lan — Launcher script for headless Libre Office session
set -e
export DISPLAY=:98
export XAUTHORITY="$HOME/.Xauthority"

PIDS=()

cleanup() {
  echo "[office-session] Cleaning up..."
  for p in "${PIDS[@]}"; do
    kill "$p" 2>/dev/null || true
  done
  rm -f /tmp/.X98-lock /tmp/.X11-unix/X98
  echo "[office-session] Done."
}
trap cleanup EXIT

rm -f /tmp/.X98-lock /tmp/.X11-unix/X98

# Xvfb
/usr/bin/Xvfb :98 -screen 0 1920x1080x24 +extension RANDR -ac &
PIDS+=($!)
sleep 0.5

# x11vnc
/usr/bin/x11vnc -display :98 -forever -shared -rfbport 5901 -nopw -xrandr &
PIDS+=($!)

# websockify -> noVNC
/usr/bin/websockify --web=/usr/share/novnc 6081 localhost:5901 &
PIDS+=($!)

# Window manager
openbox --startup &
PIDS+=($!)
sleep 1

# Taskbar
tint2 &
PIDS+=($!)
sleep 1

# Libre Office (Start Center)
if command -v libreoffice &>/dev/null; then
  libreoffice --norestore &
  PIDS+=($!)
else
  echo "[office-session] Libre Office not found!"
  exit 1
fi

wait
