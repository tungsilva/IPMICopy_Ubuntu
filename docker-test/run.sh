#!/bin/bash
# Cach dung (tu thu muc goc repo):
#   ./docker-test/run.sh        # build .deb tu source hien tai + chay test tu dong
#   ./docker-test/run.sh rdp    # mo container co xrdp o cong 3389 de test tay
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
CTX="$(mktemp -d)"
trap 'rm -rf "$CTX"' EXIT

# dong goi .deb tu source hien tai
"$ROOT/build-deb.sh" "$CTX" >/dev/null
mv "$CTX"/ipmicopy_*_all.deb "$CTX/ipmicopy.deb"
cp "$HERE"/Dockerfile "$HERE"/*.py "$HERE"/entrypoint.sh "$HERE"/run-tests.sh "$CTX/"

docker build -t ipmicopy-test "$CTX"

if [ "${1:-test}" = "rdp" ]; then
    docker run --rm -it -p 3389:3389 ipmicopy-test rdp
else
    docker run --rm ipmicopy-test test
fi
