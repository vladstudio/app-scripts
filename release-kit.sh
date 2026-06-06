#!/bin/bash
# Shared release helpers for macOS SPM apps.
# Source this, then call release_app.
#
# Usage in your release.sh:
#   #!/bin/bash
#   set -e
#   cd "$(dirname "$0")"
#   source ../app-scripts/release-kit.sh
#   release_app "MyApp" --info Info.plist
#
# Pass version as: ./release.sh 1.2.3 (auto-increments patch if omitted)

# Capture the script's own $1 before release_app consumes its args.
# (At source-time, $1 is the version passed to release.sh; inside release_app,
# $1 is the app name. So we grab it here.)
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

  # ---- Preflight ----------------------------------------------------------
  command -v gh >/dev/null 2>&1 || { echo "Error: gh CLI not installed" >&2; return 1; }
  gh auth status >/dev/null 2>&1 || { echo "Error: not logged into gh (run: gh auth login)" >&2; return 1; }
  [[ -f "$INFO_PLIST" ]] || { echo "Error: $INFO_PLIST not found" >&2; return 1; }
  [[ -x ./build.sh ]]    || { echo "Error: ./build.sh missing or not executable" >&2; return 1; }
  if ! git diff --quiet --ignore-submodules || ! git diff --cached --quiet --ignore-submodules; then
    echo "Error: working tree has uncommitted changes — commit or stash first" >&2
    return 1
  fi

  # ---- Version bump -------------------------------------------------------
  local CURRENT
  CURRENT=$(git describe --tags --abbrev=0 2>/dev/null | sed 's/^v//' || true)
  CURRENT=${CURRENT:-0.0}
  # Normalize legacy ".X" tags (boom, sans) → "0.X"
  [[ "$CURRENT" == .* ]] && CURRENT="0$CURRENT"

  local VERSION="${_RELEASE_VERSION:-${CURRENT%.*}.$((${CURRENT##*.} + 1))}"
  echo "==> $CURRENT -> $VERSION"

  plutil -replace CFBundleShortVersionString -string "$VERSION" "$INFO_PLIST"
  plutil -replace CFBundleVersion             -string "$VERSION" "$INFO_PLIST"

  # ---- Build + zip --------------------------------------------------------
  ./build.sh

  local ZIP="/tmp/${APP_NAME}.zip"
  ditto -c -k --sequesterRsrc --keepParent "/Applications/${APP_NAME}.app" "$ZIP"

  # ---- Commit, tag, push, release ----------------------------------------
  git add "$INFO_PLIST"
  git commit -m "v$VERSION"
  git tag "v$VERSION"

  local BRANCH
  BRANCH=$(git rev-parse --abbrev-ref HEAD)
  git push origin "$BRANCH" "v$VERSION"

  gh release create "v$VERSION" "$ZIP" --title "v$VERSION" --notes ""
  echo "==> Released v$VERSION"
}
