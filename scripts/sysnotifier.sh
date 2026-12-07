#!/usr/bin/env bash
# System toggle & status helper referenced by Hyprland keymaps:
#   sysnotifier.sh display-toggle | airplane-toggle | touchpad-toggle | touchpad-on | touchpad-off | reload
# Routes feedback directly to Quickshell's native OSD (with notify-send fallback).

set -uo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
TOUCHPAD_STATE_FILE="${RUNTIME_DIR}/hypr_touchpad_disabled"
DISPLAY_MODE_FILE="${RUNTIME_DIR}/hypr_display_mode"

lua_quote() {
    local s="$1"
    s="${s//$'\r'/}"
    s="${s//$'\n'/}"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    printf '"%s"' "$s"
}

show_osd() {
    local icon="$1"
    local title="$2"
    local body="${3:-}"
    local sync_key="${4:-sys}"
    local label="${title}${body:+ · ${body}}"
    if command -v quickshell >/dev/null 2>&1; then
        timeout 2 quickshell ipc call osd display "$icon" "$label" -1 >/dev/null 2>&1 && return 0
    fi
    notify-send -h "string:x-canonical-private-synchronous:${sync_key}" "$title" "$body" >/dev/null 2>&1 || true
}

detect_touchpad() {
    hyprctl devices -j 2>/dev/null \
        | jq -r '.mice[] | select(.name | test("touchpad|synaptics|elan|trackpad"; "i")) | .name' \
        | head -n1 || true
}

set_touchpad() {
    local enable="$1"
    local tp_name
    tp_name=$(detect_touchpad)
    if [[ -z "$tp_name" ]]; then
        show_osd "󰤳" "Touchpad" "No touchpad detected" "touchpad"
        return 0
    fi

    local quoted_tp
    quoted_tp=$(lua_quote "$tp_name")
    rm -f /tmp/hypr_touchpad_disabled 2>/dev/null || true

    if [[ "$enable" == "1" ]]; then
        rm -f "$TOUCHPAD_STATE_FILE"
        hyprctl eval "hl.device({ name = ${quoted_tp}, enabled = true })" >/dev/null 2>&1 || true
        show_osd "󰟸" "Touchpad" "Enabled" "touchpad"
    else
        touch "$TOUCHPAD_STATE_FILE"
        hyprctl eval "hl.device({ name = ${quoted_tp}, enabled = false })" >/dev/null 2>&1 || true
        show_osd "󰤳" "Touchpad" "Disabled" "touchpad"
    fi
}

is_any_radio_unblocked() {
    if command -v rfkill >/dev/null 2>&1; then
        if rfkill -n -o TYPE,SOFT 2>/dev/null | awk '$1 ~ /^(wlan|bluetooth)$/ && $2 == "unblocked" { found=1 } END { exit(found ? 0 : 1) }'; then
            return 0
        fi
        return 1
    fi
    local wifi_state
    wifi_state=$(nmcli radio wifi 2>/dev/null || echo "enabled")
    [[ "$wifi_state" == "enabled" ]]
}

cmd="${1:-}"

case "$cmd" in
    airplane-toggle|airplane)
        if is_any_radio_unblocked; then
            if command -v rfkill >/dev/null 2>&1; then
                rfkill block all >/dev/null 2>&1 || true
            fi
            if command -v nmcli >/dev/null 2>&1; then
                nmcli radio all off >/dev/null 2>&1 || true
            fi
            show_osd "󰀝" "Airplane mode" "Enabled (Wi-Fi & Bluetooth off)" "airplane"
        else
            if command -v rfkill >/dev/null 2>&1; then
                rfkill unblock all >/dev/null 2>&1 || true
            fi
            if command -v nmcli >/dev/null 2>&1; then
                nmcli radio all on >/dev/null 2>&1 || true
            fi
            show_osd "󰀞" "Airplane mode" "Disabled" "airplane"
        fi
        ;;

    touchpad-on)
        set_touchpad 1
        ;;

    touchpad-off)
        set_touchpad 0
        ;;

    touchpad-toggle)
        if [[ -f "$TOUCHPAD_STATE_FILE" ]]; then
            set_touchpad 1
        else
            set_touchpad 0
        fi
        ;;

    display-toggle|display)
        if command -v quickshell >/dev/null 2>&1; then
            if timeout 2 quickshell ipc call display cycle >/dev/null 2>&1; then
                exit 0
            fi
        fi

        mapfile -t mons < <(hyprctl monitors all -j 2>/dev/null | jq -r '.[].name' || true)
        if [[ "${#mons[@]}" -lt 2 ]]; then
            show_osd "󰍹" "Display" "Single display (${mons[0]:-eDP-1})" "display"
            exit 0
        fi
        int="${mons[0]}"
        ext="${mons[1]}"
        q_int=$(lua_quote "$int")
        q_ext=$(lua_quote "$ext")
        rm -f /tmp/hypr_display_mode 2>/dev/null || true
        cur=$(cat "$DISPLAY_MODE_FILE" 2>/dev/null || echo "extend")
        case "$cur" in
            extend)
                printf '%s\n' "mirror" >"$DISPLAY_MODE_FILE"
                hyprctl eval "hl.monitor({ output = ${q_ext}, mode = 'preferred', position = 'auto', scale = 1, mirror = ${q_int} })" >/dev/null 2>&1 || true
                show_osd "󰍺" "Display" "Mirroring ${int} → ${ext}" "display"
                ;;
            mirror)
                printf '%s\n' "external" >"$DISPLAY_MODE_FILE"
                hyprctl eval "hl.monitor({ output = ${q_ext}, mode = 'preferred', position = 'auto', scale = 1 })" >/dev/null 2>&1 || true
                hyprctl eval "hl.monitor({ output = ${q_int}, disabled = true })" >/dev/null 2>&1 || true
                show_osd "󰍹" "Display" "External only (${ext})" "display"
                ;;
            *)
                printf '%s\n' "extend" >"$DISPLAY_MODE_FILE"
                hyprctl eval "hl.monitor({ output = ${q_int}, mode = 'preferred', position = 'auto', scale = 1.2 })" >/dev/null 2>&1 || true
                hyprctl eval "hl.monitor({ output = ${q_ext}, mode = 'preferred', position = 'auto', scale = 1 })" >/dev/null 2>&1 || true
                show_osd "󰍺" "Display" "Extended (${int} + ${ext})" "display"
                ;;
        esac
        ;;

    reload)
        hyprctl reload >/dev/null 2>&1 || true
        timeout 2 quickshell ipc call theme reload >/dev/null 2>&1 || true
        show_osd "󰑐" "Desktop Reloaded" "Hyprland & Quickshell synced" "reload"
        ;;

    *)
        echo "Usage: $0 {display-toggle|airplane-toggle|touchpad-toggle|touchpad-on|touchpad-off|reload}"
        exit 1
        ;;
esac
