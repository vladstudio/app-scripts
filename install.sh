#!/bin/bash
# Template installer for vladstudio menubar apps.
# Copy this file into each app's repo as install.sh and set APP_NAME.
set -e

APP_NAME="APPNAME"              # e.g. Boom
APP_REPO="vladstudio/REPO"      # e.g. vladstudio/boom

APP_PATH="/Applications/$APP_NAME.app"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "↓ Downloading $APP_NAME"
curl -fsSL "https://github.com/$APP_REPO/releases/latest/download/$APP_NAME.zip" -o "$TMP/$APP_NAME.zip"

echo "Extracting"
ditto -xk "$TMP/$APP_NAME.zip" "$TMP"
[ -d "$TMP/$APP_NAME.app" ] || { echo "Archive did not contain $APP_NAME.app"; exit 1; }

# Stop the running app so we can replace it.
pkill -x "$APP_NAME" 2>/dev/null || true

# /Applications is user-writable on most personal Macs; fall back to sudo if not.
[ -w /Applications ] && SUDO= || SUDO=sudo
$SUDO rm -rf "$APP_PATH"
$SUDO ditto "$TMP/$APP_NAME.app" "$APP_PATH"

# Belt-and-suspenders: strip quarantine in case anything in the chain tagged it.
xattr -dr com.apple.quarantine "$APP_PATH" 2>/dev/null || true

open "$APP_PATH"
echo "✓ $APP_NAME installed"
