#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$(uname -s)" = Darwin ] || { echo 'macOS is required' >&2; exit 1; }
version=${VERSION:-0.0.0}
bundle_id=${MACOS_BUNDLE_ID:-io.github.mtaschenberger.pdf-slide-viewer}
# Restrict values before inserting them into the plist.
printf '%s\n' "$version" | /usr/bin/grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$' || {
  echo 'VERSION must be a numeric major.minor.patch version' >&2; exit 1;
}
case "$bundle_id" in ''|*[!A-Za-z0-9.-]*) echo 'Invalid MACOS_BUNDLE_ID' >&2; exit 1;; esac
export MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET:-15.0}
./scripts/build.sh
app='build/bin/PDF Slide Viewer.app'
# Replace the bundle so an earlier signature cannot survive a rebuild.
if [ -d "$app" ]; then rm -rf "$app"; fi
mkdir -p "$app/Contents/MacOS"
cp build/bin/pdf-viewer "$app/Contents/MacOS/pdf-viewer"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>pdf-viewer</string>
<key>CFBundleIdentifier</key><string>$bundle_id</string>
<key>CFBundleName</key><string>PDF Slide Viewer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$version</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>$MACOSX_DEPLOYMENT_TARGET</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
printf 'Created %s\n' "$app"
