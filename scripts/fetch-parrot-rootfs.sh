#!/bin/sh
# ambil rootfs parrot core buat dibundel ke apk. file-nya ~102 MB,
# makanya nggak ikut commit — download di sini tiap mau build offline.
set -eu

URL="${PARROT_ROOTFS_URL:-https://github.com/nopvi/rootfs/releases/download/rootfs-2026.12.14-1821/parrot-arm64-core.tar.gz}"
OUT="${1:-android/app/src/main/assets/rootfs/parrotos-rootfs-arm64.tgz}"
SHA="${PARROT_ROOTFS_SHA256:-376e6cdee806070fc508d97730d7ccf29be4a5e94522e30069837cf54011b67f}"

mkdir -p "$(dirname "$OUT")"
echo "download parrot core -> $OUT"
curl -fL -o "$OUT" "$URL"

if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$OUT" | awk '{print $1}')
else
    actual=$(shasum -a 256 "$OUT" | awk '{print $1}')
fi
if [ "$actual" != "$SHA" ]; then
    echo "sha256 mismatch: got $actual want $SHA" >&2
    exit 1
fi
printf '%s  %s\n' "$actual" "$(basename "$OUT")" > "$OUT.sha256"
echo "ok, sha256 cocok"
