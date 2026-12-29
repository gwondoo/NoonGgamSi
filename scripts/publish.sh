#!/bin/bash
set -euo pipefail
: "${GH_TOKEN:?}"
tag=${GITHUB_REF_NAME:?}
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
repo=gwondoo/NoonGgamSwi-Releases
cd .build
file=NoonGgamSwi.dmg
codesign --verify --strict "$file"
xcrun stapler validate "$file"
shasum -a 256 -c "$file.sha256"
[[ "$(gh api "repos/$repo" --jq .visibility)" == public ]]
gh release create "$tag" --repo "$repo" --target main --draft \
  --title "눈깜쉬 $tag" --notes "macOS 13+ · Apple Silicon / Intel. Download NoonGgamSwi.dmg." \
  "$file" "$file.sha256"
gh release edit "$tag" --repo "$repo" --draft=false
