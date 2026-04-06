#!/bin/bash
# Shared build helpers for macOS SPM apps.
# Source this, then call build_app.
#
# Usage in your build.sh:
#   #!/bin/bash
#   set -e
#   cd "$(dirname "$0")"
#   source ../mac-scripts/build-kit.sh
#   build_app "MyApp" --binary myapp \
#     --info Info.plist \
#     --resources "menubar.png" \
#     --bundle .build/release/myapp_myapp.bundle \
#     --entitlements App.entitlements
#
# App icon: place {appname}.png (1024x1024) at repo root.
# AppIcon.icns is auto-generated during build.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIGN_IDENTITY="Developer ID Application: Vladislav Gerasimov (KY2XF9L8D4)"

build_app() {
  local APP_NAME="$1"; shift

  # Defaults
  local BINARY="$APP_NAME"
  local INFO_PLIST="Info.plist"
  local RESOURCES=""
  local BUNDLE=""
  local ENTITLEMENTS=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --binary)      BINARY="$2"; shift 2 ;;
      --info)        INFO_PLIST="$2"; shift 2 ;;
      --resources)   RESOURCES="$2"; shift 2 ;;
      --bundle)      BUNDLE="$2"; shift 2 ;;
      --entitlements) ENTITLEMENTS="$2"; shift 2 ;;
      *) echo "Unknown option: $1" >&2; return 1 ;;
    esac
  done

  # Build
  swift build -c release

  # Auto-generate app icon from {appname}.png if present
  local ICON_SRC
  ICON_SRC="$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]').png"
  if [[ -f "$ICON_SRC" ]]; then
    "$SCRIPTS_DIR/generate-icons.sh" "$ICON_SRC" AppIcon.icns
  fi

  # Assemble .app bundle
  local APP="/tmp/${APP_NAME}.app"
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  cp "$INFO_PLIST" "$APP/Contents/"
  cp ".build/release/$BINARY" "$APP/Contents/MacOS/"

  # Resources (space-separated paths/globs — no spaces in filenames)
  if [[ -n "$RESOURCES" ]]; then
    for r in $RESOURCES; do
      cp "$r" "$APP/Contents/Resources/" 2>/dev/null || true
    done
  fi

  # SPM resource bundle
  if [[ -n "$BUNDLE" ]]; then
    cp -r "$BUNDLE" "$APP/Contents/Resources/" 2>/dev/null || true
  fi

  # App icon (auto-generated or pre-existing)
  [[ -f "AppIcon.icns" ]] && cp "AppIcon.icns" "$APP/Contents/Resources/"

  # Code sign (use app-specific entitlements or shared base)
  local ENT="${ENTITLEMENTS:-$SCRIPTS_DIR/base.entitlements}"
  codesign --force --options runtime --entitlements "$ENT" \
    --sign "$SIGN_IDENTITY" "$APP"

  # Install
  pkill -x "$APP_NAME" 2>/dev/null || true
  sleep 0.3
  rm -rf "/Applications/${APP_NAME}.app"
  mv "$APP" /Applications/
  touch "/Applications/${APP_NAME}.app"
  open "/Applications/${APP_NAME}.app"
  echo "==> Installed ${APP_NAME}.app"
}
