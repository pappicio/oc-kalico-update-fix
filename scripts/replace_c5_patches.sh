#!/bin/sh
# The old plugin c5-patches had the patches of oc-c5-pickup-patch, oc-afc-restore-patch and oc-kalico-update-fix together.
# The same file is in these three; run by install and update. If the old one is there: installs the ones of the three that are
# missing, so that no patch is lost, and removes the old one. In the background, when the oc-plugin running now has finished.
set -u
ROOT="${OC_ROOT:-/usr/data/opencreator}"
PLUGINS="$ROOT/plugins"
OCP="$ROOT/plugin-manager/oc-plugin"
GIT="${OC_PEER_GIT:-https://github.com/pappicio}"
NEW="oc-c5-pickup-patch oc-afc-restore-patch oc-kalico-update-fix"
LOG=/tmp/replace-c5-patches.log
# from 2.0.0 c5-patches has no patches, and does this by itself
old() { grep -q klippy_extras "$PLUGINS/c5-patches/opencreator-plugin.json" 2>/dev/null; }
old && [ -f "$OCP" ] || exit 0
# installed by this same script, further down
[ "${OC_C5_REPLACING:-}" != 1 ] || exit 0

oc_plugin_works() {
    for f in /proc/[0-9]*/cmdline; do
        tr '\0' ' ' 2>/dev/null < "$f" | grep -q 'oc_plugin\.py.* \(install\|update\|remove\)\( \|$\)' && return 0
    done 2>/dev/null
    return 1
}

if [ "${1:-}" != --now ]; then
    echo "The old plugin c5-patches is replaced by: $NEW. In a moment the missing ones are installed and it is removed ($LOG)."
    # a copy: an update can change this file while it runs
    cp "$0" /tmp/replace-c5-patches.sh || exit 0
    S=""; ! command -v setsid >/dev/null 2>&1 || S=setsid
    $S sh /tmp/replace-c5-patches.sh --now < /dev/null > "$LOG" 2>&1 &
    exit 0
fi

trap '' HUP
LOCK=/tmp/.replace-c5-patches
mkdir "$LOCK" 2>/dev/null || exit 0
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
cd /
export OC_NO_PEER=1 OC_C5_REPLACING=1
RES_OPTIONS="${RES_OPTIONS:-single-request-reopen timeout:2 attempts:5}"; export RES_OPTIONS
n=0
while oc_plugin_works && [ "$n" -lt 360 ]; do sleep "${OC_WAIT:-5}"; n=$((n + 1)); done
old || exit 0
for id in $NEW; do
    [ -f "$PLUGINS/$id/opencreator-plugin.json" ] || sh "$OCP" install --no-restart "$GIT/$id"
    # without it a patch would be lost: the old plugin stays, and the next install or update of one of the three tries again
    [ -f "$PLUGINS/$id/opencreator-plugin.json" ] || { echo "$id not installed: c5-patches stays for now"; exit 0; }
done
MRCONF="$ROOT/klipper/config/moonraker.conf"
if grep -q '^\[\(kalico_runtime_patch\|klippy_not_ready_patch\)\]' "$MRCONF" 2>/dev/null; then
    cp -p "$MRCONF" "$MRCONF.bak.c5-patches"
    sed '/^\[\(kalico_runtime_patch\|klippy_not_ready_patch\)\][[:space:]]*$/d' "$MRCONF.bak.c5-patches" > "$MRCONF.new" && cat "$MRCONF.new" > "$MRCONF"
    rm -f "$MRCONF.new"
fi
# it restarts Klipper and Moonraker too, but not during a print
sh "$OCP" remove c5-patches
