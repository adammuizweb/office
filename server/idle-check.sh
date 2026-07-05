#!/bin/bash
# o.lan — Auto-stop idle sessions
# Run via cron or systemd timer every minute

IDLE_TIMEOUT="${IDLE_TIMEOUT:-30}"  # minutes

check_service() {
  local SERVICE="$1"
  shift
  local PORTS=("$@")
  local IDLE_FILE="/tmp/vnc-idle-${SERVICE}"

  local ACTIVE=$(systemctl is-active "$SERVICE" 2>/dev/null)
  if [ "$ACTIVE" != "active" ]; then
    rm -f "$IDLE_FILE"
    return 0
  fi

  local HAS_CLIENTS=false
  for PORT in "${PORTS[@]}"; do
    if ss -tnH state ESTAB "( src :${PORT} )" 2>/dev/null | grep -q .; then
      HAS_CLIENTS=true
      break
    fi
  done

  if $HAS_CLIENTS; then
    date +%s > "$IDLE_FILE"
    return 0
  fi

  if [ -f "$IDLE_FILE" ]; then
    local LAST_ACTIVE=$(cat "$IDLE_FILE")
    local NOW=$(date +%s)
    local ELAPSED=$(( (NOW - LAST_ACTIVE) / 60 ))
    if [ "$ELAPSED" -ge "$IDLE_TIMEOUT" ]; then
      systemctl stop "$SERVICE"
      rm -f "$IDLE_FILE"
    fi
  else
    date +%s > "$IDLE_FILE"
  fi
}

check_service "office-session.service" 5901 6081
