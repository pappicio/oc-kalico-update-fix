#!/bin/sh
# Other side (SoC / SBC), API Server and Mode Monitor: asks, and installs only what is missing. Never fatal.
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
sh "$DIR/scripts/oc-peer.sh" soc "${1:-}" || true
# the old plugin that had this patch together with the other two: it is replaced and removed
sh "$DIR/scripts/replace_c5_patches.sh" || true
exit 0
