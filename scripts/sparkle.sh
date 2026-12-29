#!/bin/bash
set -euo pipefail
sparkle="$PWD/.build/Sparkle-2.11.1"
if [[ ! -d "$sparkle/Sparkle.framework" ]]; then
    mkdir -p "$sparkle"
    (
        cd "$sparkle"
        curl --fail --silent --show-error --location --retry 3 \
          https://github.com/sparkle-project/Sparkle/releases/download/2.11.1/Sparkle-2.11.1.tar.xz -o archive.tar.xz
        echo 'd1ab0b72bb04127d1bc3c530a65521a69399149c772d18937e4b5a18a73ade98  archive.tar.xz' | shasum -a 256 -c -
        tar xf archive.tar.xz
    )
fi
