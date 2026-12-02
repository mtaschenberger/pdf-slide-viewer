#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
if [ "${BUILD_FRONTEND:-1}" = 1 ]; then
  (cd frontend && npm ci && npm run build)
fi
mkdir -p build/bin
binary=build/bin/pdf-viewer
ldflags='-s -w'
if [ "$(go env GOOS)" = windows ]; then
  binary="$binary.exe"
  ldflags="$ldflags -H windowsgui"
fi
if [ "$(go env GOOS)" = darwin ] && [ -n "${MACOSX_DEPLOYMENT_TARGET:-}" ]; then
  ldflags="$ldflags -extldflags=-mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET"
fi
go build -trimpath -tags production -ldflags "$ldflags" -o "$binary" .
