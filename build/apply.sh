#!/bin/bash
# Usage: build/apply.sh /path/to/lineage [repo ...]
# Checks every patch first and changes nothing if one does not fit.
set -euo pipefail
[ $# -ge 1 ] || { echo "usage: $0 /path/to/lineage [repo ...]" >&2; exit 2; }
root=$(cd "$1" && pwd); shift
here=$(cd "$(dirname "$0")/.." && pwd)
only=" $* "
list=()
while IFS=$'\t' read -r path base url; do
  case "$path" in owly|razr-airdrop-app) continue ;; esac   # built separately, see README
  [ $# -gt 0 ] && [[ "$only" != *" $path "* ]] && continue
  list+=("$path")
  repo="$root/$path"
  [ -d "$repo" ] || { echo "missing: $path" >&2; exit 1; }
  [ -z "$(git -C "$repo" status --porcelain)" ] || { echo "not clean: $path" >&2; exit 1; }
  [ "$(git -C "$repo" rev-parse HEAD)" = "$base" ] || echo "note: $path is not at the tested commit $base"
  git -C "$repo" apply --check "$here/patches/${path//\//__}.patch" || { echo "does not apply: $path" >&2; exit 1; }
done < "$here/patches/BASES.tsv"
for path in "${list[@]}"; do
  git -C "$root/$path" apply --whitespace=nowarn "$here/patches/${path//\//__}.patch"
  echo "patched: $path"
done
dev="$root/device/xiaomi/beryllium-mainline"
if [ -f "$dev/airdrop/Android.bp" ] && { [ ! -f "$dev/airdrop/prebuilts/owly" ] || [ ! -f "$dev/airdrop/prebuilts/RazrAirDrop.apk" ]; }; then
  # The app and the owly binary are not in this repository: leave AirDrop out of the ROM.
  mv "$dev/airdrop/Android.bp" "$dev/airdrop/Android.bp.disabled"
  sed -i '/^# AirDrop$/,/^$/d' "$dev/device.mk"
  echo "AirDrop left out (prebuilts missing, see README)"
fi
echo "Done. Add the firmware and sensor files before building, see README."
