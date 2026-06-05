#!/bin/bash
# Fully removes the StopYouTube enforcement daemon and cleans /etc/hosts.
# Requires admin; run with: sudo ./uninstall.sh
set -euo pipefail

LABEL="com.gaurav.stopyoutube.helper"
PLIST="/Library/LaunchDaemons/${LABEL}.plist"
HELPER="/usr/local/libexec/stopyoutube-helperd"
SHARED="/usr/local/var/stopyoutube"
HOSTS="/etc/hosts"
START="# === STOPYOUTUBE START ==="
END="# === STOPYOUTUBE END ==="

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run with sudo: sudo $0"
    exit 1
fi

echo "==> Stopping daemon"
launchctl bootout "system/${LABEL}" 2>/dev/null || true

echo "==> Unlocking and cleaning /etc/hosts"
chflags nouchg "$HOSTS" 2>/dev/null || true
if grep -q "$START" "$HOSTS"; then
    # Delete everything between the markers, inclusive.
    sed -i '' "/$START/,/$END/d" "$HOSTS"
fi
dscacheutil -flushcache 2>/dev/null || true
killall -HUP mDNSResponder 2>/dev/null || true

echo "==> Removing files"
rm -f "$PLIST" "$HELPER"
rm -rf "$SHARED"

echo "Done. StopYouTube enforcement removed."
