#!/bin/sh
# Other side (SoC / SBC), API Server and Mode Monitor: asks, and installs only what is missing. Never fatal.
DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
sh "$DIR/scripts/oc-peer.sh" soc "${1:-}" || true
# the plugin that had this patch together with the others: both can stay, but the old one also changes the head pickup
if grep -q klippy_extras "$DIR/../c5-patches/opencreator-plugin.json" 2>/dev/null; then
    echo "The old plugin c5-patches is still installed. To replace it: oc-plugin update c5-patches"
fi
exit 0
