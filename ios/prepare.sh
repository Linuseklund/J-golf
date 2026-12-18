#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p Web
cp ../index.html ../icon-*.png Web/
xcodegen generate
