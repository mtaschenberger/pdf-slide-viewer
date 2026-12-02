#!/bin/bash
# Ad hoc sign the finished app; no certificate, account or network is needed.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin ]] || { echo 'macOS is required' >&2; exit 1; }
output=${1:?Usage: sign-macos.sh output.zip}
app='build/bin/PDF Slide Viewer.app'
[[ -x "$app/Contents/MacOS/pdf-viewer" ]] || { echo 'Build the app first' >&2; exit 1; }
# The current bundle contains one executable and no nested frameworks/helpers.
# Sign the enclosing bundle after all files and metadata have been written.
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
mkdir -p "$(dirname "$output")"
ditto -c -k --sequesterRsrc --keepParent "$app" "$output"
printf 'Ad hoc signed archive (not notarized): %s\n' "$output"
