#!/usr/bin/env bash
# Caffeine toggle using systemd-inhibit (--what=idle) so hypridle stays running
# and before_sleep_cmd / after_sleep_cmd always fire on lid close or suspend.

set -uo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
STATE_FILE="${RUNTIME_DIR}/dshell_caffeine_on"
PID_FILE="${RUNTIME_DIR}/dshell_caffeine.pid"
LOCK_FILE="${RUNTIME_DIR}/dshell_caffeine.lock"
LEGACY_STATE_FILE="/tmp/caffeine_on"

# Serialize concurrent invocations so rapid toggles cannot spawn duplicate inhibitors
exec 9>"$LOCK_FILE" 2>/dev/null && flock -w 2 9 2>/dev/null || true

# Clean up any legacy /tmp flag file
rm -f "$LEGACY_STATE_FILE" 2>/dev/null || true

show_osd() {
  local icon="$1"
  local label="$2"
  local body="$3"
  if command -v quickshell >/dev/null 2>&1; then
    timeout 2 quickshell ipc call osd display "$icon" "$label" -1 >/dev/null 2>&1 && return 0
  fi
  notify-send -h string:x-canonical-private-synchronous:caffeine "$label" "$body" -i coffee >/dev/null 2>&1 || true
}

read_inhibitor_pid() {
  if [[ -f "$PID_FILE" ]]; then
    local pid
    pid=$(tr -dc '0-9' < "$PID_FILE" 2>/dev/null || true)
    if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
      local comm
      comm=$(ps -p "$pid" -o comm= 2>/dev/null | tr -d '[:space:]' || true)
      if [[ "$comm" == "systemd-inhibit" ]]; then
        echo "$pid"
        return 0
      fi
    fi
  fi
  return 1
}

UNIT_NAME="dshell-caffeine.service"

unit_is_active() {
  command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet "$UNIT_NAME" 2>/dev/null
}

is_active() {
  if unit_is_active || read_inhibitor_pid >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

cleanup_stale() {
  rm -f "$PID_FILE" "$STATE_FILE" "$LEGACY_STATE_FILE"
}

enable_caffeine() {
  if is_active; then
    # Ensure flag file stays synced with live inhibitor
    [[ -f "$STATE_FILE" ]] || touch "$STATE_FILE"
    return 0
  fi

  cleanup_stale

  if command -v systemd-run >/dev/null 2>&1 && systemd-run \
      --user \
      --unit="$UNIT_NAME" \
      --collect \
      --quiet \
      --property=Description="dshell Caffeine Idle Inhibitor" \
      -- systemd-inhibit \
        --what=idle \
        --who=dshell-caffeine \
        --why="Caffeine mode active" \
        --mode=block \
        sleep infinity >/dev/null 2>&1; then
    touch "$STATE_FILE"
    show_osd "󰅶" "Caffeine Enabled" "Idle timers inhibited (sleep lock stays active)"
    return 0
  fi

  nohup systemd-inhibit \
    --what=idle \
    --who=dshell-caffeine \
    --why="Caffeine mode active" \
    --mode=block \
    sleep infinity </dev/null >/dev/null 2>&1 &
  local pid=$!
  disown "$pid" 2>/dev/null || true

  printf '%s\n' "$pid" > "$PID_FILE"
  touch "$STATE_FILE"
  show_osd "󰅶" "Caffeine Enabled" "Idle timers inhibited (sleep lock stays active)"
}

disable_caffeine() {
  local was_on=0
  if unit_is_active; then
    was_on=1
    systemctl --user stop "$UNIT_NAME" >/dev/null 2>&1 || true
  fi
  local pid
  if pid=$(read_inhibitor_pid); then
    was_on=1
    kill "$pid" 2>/dev/null || true
  elif [[ -f "$STATE_FILE" ]]; then
    was_on=1
  fi

  cleanup_stale

  if [[ "$was_on" -eq 1 ]]; then
    show_osd "󰛊" "Caffeine Disabled" "Idle management resumed"
  fi
}

toggle_caffeine() {
  if is_active; then
    disable_caffeine
  else
    enable_caffeine
  fi
}

case "${1:-}" in
"on")
  enable_caffeine
  ;;
"off")
  disable_caffeine
  ;;
"toggle")
  toggle_caffeine
  ;;
"status")
  if is_active; then
    echo "on"
    exit 0
  else
    cleanup_stale
    echo "off"
    exit 1
  fi
  ;;
*)
  echo "Usage: $0 {on|off|toggle|status}"
  exit 1
  ;;
esac
