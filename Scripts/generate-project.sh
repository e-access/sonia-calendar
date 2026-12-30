#!/bin/sh
# Creates App/SoniaCalendar.xcodeproj from App/project.yml. Uses an installed XcodeGen, or downloads a fixed version.
set -eu
cd "$(dirname "$0")/.."

if command -v xcodegen >/dev/null; then
  xcodegen=xcodegen
else
  version=2.49.1
  checksum=85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b
  folder="${TMPDIR:-/tmp}/xcodegen-$version"
  if [ ! -x "$folder/xcodegen/bin/xcodegen" ]; then
    mkdir -p "$folder"
    curl -fsSL -o "$folder/xcodegen.zip" \
      "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip"
    echo "$checksum  $folder/xcodegen.zip" | shasum -a 256 -c -
    unzip -q "$folder/xcodegen.zip" -d "$folder"
  fi
  xcodegen="$folder/xcodegen/bin/xcodegen"
fi
"$xcodegen" generate --spec App/project.yml
