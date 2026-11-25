#!/bin/bash
# Test tu dong IPMICopy trong phien XFCE/X11, mo phong moi truong xrdp:
# XDG_SESSION_TYPE rong/sai, khong co WAYLAND_DISPLAY.
set -u

PASS=0; FAIL=0
ok()   { echo "  [PASS] $*"; PASS=$((PASS+1)); }
bad()  { echo "  [FAIL] $*"; FAIL=$((FAIL+1)); }

# Truong hop xau nhat cua xrdp: ~/.xsession chi chay xfce4-session nen
# khong co XDG_CURRENT_DESKTOP/DESKTOP_SESSION, XDG_SESSION_TYPE rong.
export DISPLAY=:99
unset WAYLAND_DISPLAY XDG_SESSION_TYPE XDG_CURRENT_DESKTOP DESKTOP_SESSION
OUT=/tmp/typed.txt
SAMPLE='Xin chào IPMI! echo "a b" | grep -c x; ls ~/ $HOME 123'

echo "== Khoi dong Xvfb + XFCE"
Xvfb :99 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 &
for _ in $(seq 50); do xdpyinfo >/dev/null 2>&1 && break; sleep 0.2; done
eval "$(dbus-launch --sh-syntax)"
mkdir -p ~/.config/ipmicopy && echo on > ~/.config/ipmicopy/state
xfce4-session >/tmp/xfce.log 2>&1 &
for _ in $(seq 100); do pgrep -x xfsettingsd >/dev/null && break; sleep 0.2; done
sleep 3

PROP='/commands/custom/<Primary><Alt><Shift>v'
echo "== Test 1: dang nhap XFCE (khong mo app) -> autostart tu gan phim tat"
VAL=$(xfconf-query -c xfce4-keyboard-shortcuts -p "$PROP" 2>&1)
[ "$VAL" = "/usr/bin/ipmicopy-paste" ] && ok "autostart da gan phim tat -> $VAL" || bad "xfconf: '$VAL'"

echo "== Test 1b: ipmicopy --register-shortcut gan lai va thoat ngay (khong mo GUI)"
xfconf-query -c xfce4-keyboard-shortcuts -p "$PROP" -r 2>/dev/null
if timeout 15 /usr/bin/ipmicopy --register-shortcut; then
    VAL=$(xfconf-query -c xfce4-keyboard-shortcuts -p "$PROP" 2>&1)
    [ "$VAL" = "/usr/bin/ipmicopy-paste" ] && ok "gan lai thanh cong" || bad "xfconf: '$VAL'"
else
    bad "--register-shortcut khong thoat trong 15s"
fi
sleep 2

run_typing_test() {  # $1 = ten test, $2 = lenh kich hoat
    rm -f "$OUT"
    python3 /opt/ipmitest/target_window.py "$OUT" &
    local tpid=$!
    local wid=""
    for _ in $(seq 50); do wid=$(xdotool search --name '^ipmi-target$' 2>/dev/null | head -1); [ -n "$wid" ] && break; sleep 0.2; done
    xdotool windowactivate --sync "$wid" 2>/dev/null; xdotool windowfocus --sync "$wid" 2>/dev/null
    sleep 1
    printf '%s' "$SAMPLE" | xclip -selection clipboard
    eval "$2"
    sleep 5
    local got; got=$(cat "$OUT" 2>/dev/null)
    if [ "$got" = "$SAMPLE" ]; then ok "$1"; else bad "$1"; echo "      mong doi: $SAMPLE"; echo "      nhan duoc: $got"; fi
    kill $tpid 2>/dev/null; wait $tpid 2>/dev/null
}

echo "== Test 2: chay truc tiep ipmicopy-paste (XDG_SESSION_TYPE=wayland bi ke thua sai)"
run_typing_test "go dung noi dung clipboard" \
    "XDG_SESSION_TYPE=wayland IPMICOPY_STARTUP_DELAY_MS=300 /usr/bin/ipmicopy-paste"

echo "== Test 3: bam phim tat Ctrl+Alt+Shift+V qua XFCE"
run_typing_test "phim tat XFCE kich hoat va go dung" \
    "xdotool key ctrl+alt+shift+v"

echo "== Test 4: trang thai OFF thi khong go"
echo off > ~/.config/ipmicopy/state
rm -f "$OUT"; printf '%s' "$SAMPLE" | xclip -selection clipboard
/usr/bin/ipmicopy-paste
[ ! -s "$OUT" ] && ok "OFF -> khong go gi" || bad "OFF van go"

echo
echo "== Ket qua: $PASS pass, $FAIL fail"
[ "$FAIL" -eq 0 ]
