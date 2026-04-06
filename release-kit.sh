#!/bin/bash
# Shared release helpers for macOS SPM apps.
# Source this, then call release_app.
#
# Usage in your release.sh:
#   #!/bin/bash
#   set -e
#   cd "$(dirname "$0")"
#   source ../mac-scripts/release-kit.sh
#   release_app "MyApp" --info Info.plist
#
# Pass version as: ./release.sh 1.2.3 (auto-increments patch if omitted)

# Capture the script's own $1 before release_app consumes args
_RELEASE_VERSION="${1:-}"

release_app() {
  local APP_NAME="$1"; shift

  local INFO_PLIST="Info.plist"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --info) INFO_PLIST="$2"; shift 2 ;;
      *) echo "Unknown option: $1" >&2; return 1 ;;
    esac
  done

  # Version bump
  local CURRENT
  CURRENT=$(git describe --tags --abbrev=0 2>/dev/null | sed 's/^v//' || true)
  CURRENT=${CURRENT:-0.0}
  local VERSION="${_RELEASE_VERSION:-${CURRENT%.*}.$((${CURRENT##*.} + 1))}"
  echo "==> $CURRENT -> $VERSION"

  plutil -replace CFBundleShortVersionString -string "$VERSION" "$INFO_PLIST"
  plutil -replace CFBundleVersion -string "$VERSION" "$INFO_PLIST"

  # Build (delegates to app's own build.sh)
  ./build.sh

  # Zip
  local ZIP="/tmp/${APP_NAME}.zip"
  ditto -c -k --sequesterRsrc --keepParent "/Applications/${APP_NAME}.app" "$ZIP"

  # Git tag + GitHub release
  git add "$INFO_PLIST"
  git commit -m "v$VERSION"
  git tag "v$VERSION"
  git push && git push --tags

  gh release create "v$VERSION" "$ZIP" --title "v$VERSION" --notes ""
  echo "==> Released v$VERSION"
}
