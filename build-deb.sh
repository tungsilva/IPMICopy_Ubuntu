#!/bin/bash
# Dong goi .deb tu source: ./build-deb.sh [thu_muc_dau_ra]  -> ipmicopy_<version>_all.deb
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$ROOT}"
VER="$(sed -n 's/^Version: //p' "$ROOT/packaging/control")"
B="$(mktemp -d)"; trap 'rm -rf "$B"' EXIT

install -Dm644 "$ROOT/packaging/control"  "$B/DEBIAN/control"
install -Dm755 "$ROOT/packaging/postinst" "$B/DEBIAN/postinst"
install -Dm755 "$ROOT/ipmicopy_gui.py"    "$B/usr/bin/ipmicopy"
install -Dm755 "$ROOT/ipmicopy.sh"        "$B/usr/bin/ipmicopy-paste"
install -Dm644 "$ROOT/assets/logo.png"    "$B/usr/share/ipmicopy/logo.png"
install -Dm644 "$ROOT/packaging/ipmicopy.desktop"           "$B/usr/share/applications/ipmicopy.desktop"
install -Dm644 "$ROOT/packaging/ipmicopy-autostart.desktop" "$B/etc/xdg/autostart/ipmicopy-shortcut.desktop"
install -Dm644 "$ROOT/packaging/ydotoold.service"           "$B/lib/systemd/system/ydotoold.service"

dpkg-deb --build --root-owner-group "$B" "$OUT/ipmicopy_${VER}_all.deb"
