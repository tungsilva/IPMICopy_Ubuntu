#!/usr/bin/env bash
# ipmicopy: "paste" clipboard content into an IPMI/BMC HTML5 KVM console
# by simulating real keystrokes, since those consoles redirect keyboard
# input but do not support native clipboard paste.
set -euo pipefail

# Nhan dien Wayland/X11 dua vao socket thuc te thay vi XDG_SESSION_TYPE:
# trong phien Remote Desktop (xrdp + XFCE) bien nay thuong bi rong, "tty",
# hoac bi ke thua sai thanh "wayland" tu phien GNOME tai cho.
if [ -n "${IPMICOPY_SESSION:-}" ]; then
    SESSION_TYPE="$IPMICOPY_SESSION"
elif [ -n "${WAYLAND_DISPLAY:-}" ]; then
    SESSION_TYPE="wayland"
elif [ -n "${DISPLAY:-}" ]; then
    SESSION_TYPE="x11"
else
    SESSION_TYPE="${XDG_SESSION_TYPE:-x11}"
fi
TYPE_DELAY_MS="${IPMICOPY_DELAY_MS:-15}"   # per-keystroke delay, tune if console drops chars
STARTUP_DELAY_MS="${IPMICOPY_STARTUP_DELAY_MS:-900}"  # cho ky hoi de nha to hop phim tat truoc khi go
export YDOTOOL_SOCKET="${YDOTOOL_SOCKET:-/run/ydotoold.socket}"
STATE_FILE="$HOME/.config/ipmicopy/state"

notify() {
    return 0  # thông báo popup đã bị tắt
}

check_enabled() {
    [ -f "$STATE_FILE" ] && [ "$(cat "$STATE_FILE")" = "on" ]
}

get_clipboard() {
    if [ "$SESSION_TYPE" = "wayland" ]; then
        command -v wl-paste >/dev/null 2>&1 || { notify "Thiếu wl-clipboard (wl-paste)"; exit 1; }
        wl-paste --no-newline 2>/dev/null || true
    else
        command -v xclip >/dev/null 2>&1 || { notify "Thiếu xclip"; exit 1; }
        xclip -selection clipboard -o 2>/dev/null || true
    fi
}

type_text() {
    local text="$1"
    # doi de nguoi dung kip nha to hop phim tat truoc khi go, khong gia lap
    # nha modifier nua vi co the vo tinh kich hoat cu chi cua GNOME Shell
    # (vd cham Super mo Activities) khi gui su kien nha phim gia
    sleep "$(awk "BEGIN {print $STARTUP_DELAY_MS/1000}")"

    if [ "$SESSION_TYPE" = "wayland" ]; then
        command -v ydotool >/dev/null 2>&1 || { notify "Thiếu ydotool"; exit 1; }
        ydotool type --key-delay "$TYPE_DELAY_MS" -- "$text"
    else
        command -v xdotool >/dev/null 2>&1 || { notify "Thiếu xdotool"; exit 1; }
        # --clearmodifiers: xdotool tu nha cac modifier dang giu truoc khi go,
        # roi phuc hoi lai sau, nen khong can xu ly them nhu ben ydotool
        xdotool type --clearmodifiers --delay "$TYPE_DELAY_MS" -- "$text"
    fi
}

main() {
    if ! check_enabled; then
        notify "Đang OFF, bỏ qua (mở app IPMICopy để bật ON)"
        exit 0
    fi

    local text
    text="$(get_clipboard)"
    if [ -z "$text" ]; then
        notify "Clipboard trống, không có gì để gõ"
        exit 0
    fi
    type_text "$text"
    notify "Đã gõ ${#text} ký tự vào console"
}

main
