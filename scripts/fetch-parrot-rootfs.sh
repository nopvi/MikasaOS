#!/bin/sh
# fetch the parrot core rootfs to bundle into the apk. the file is ~102 MB,
# so it is not committed — download it here whenever you want an offline build.
set -eu

URL="${PARROT_ROOTFS_URL:-https://github.com/nopvi/rootfs/releases/download/rootfs-2026.12.14-1821/parrot-arm64-core.tar.gz}"
OUT="${1:-android/app/src/main/assets/rootfs/parrotos-rootfs-arm64.tgz}"
SHA="${PARROT_ROOTFS_SHA256:-376e6cdee806070fc508d97730d7ccf29be4a5e94522e30069837cf54011b67f}"

mkdir -p "$(dirname "$OUT")"
echo "downloading parrot core -> $OUT"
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
echo "ok, checksum matches"
