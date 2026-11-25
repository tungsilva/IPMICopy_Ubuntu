#!/bin/bash
# test  : chay bo test tu dong (Xvfb + XFCE), tra ve exit code 0 neu PASS
# rdp   : bat xrdp tren cong 3389 de dang nhap Remote Desktop test tay
set -e
case "${1:-test}" in
    test)
        exec su tester -c /opt/ipmitest/run-tests.sh
        ;;
    rdp)
        mkdir -p /run/dbus && dbus-daemon --system --fork || true
        /usr/sbin/xrdp-sesman
        echo "xrdp dang chay: ket noi RDP toi localhost:3389, user/pass: tester/tester"
        exec /usr/sbin/xrdp --nodaemon
        ;;
    *)
        exec "$@"
        ;;
esac
