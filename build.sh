#!/bin/bash
# ./build.sh          build build/Barista.app
# ./build.sh test     build and run the tests
# ./build.sh install  build, copy to ~/Applications and launch
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
flags=(-O -swift-version 5 -target "$(uname -m)-apple-macos13.0" -module-cache-path build/cache)

if [[ "${1:-}" == test ]]; then
    swiftc "${flags[@]}" Sources/KeepAwake.swift Sources/MenuController.swift Tests/main.swift -o build/tests
    exec build/tests "${@:2}"
fi

app=build/Barista.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
swiftc "${flags[@]}" Sources/*.swift -o "$app/Contents/MacOS/Barista"
codesign --force --sign - "$app"
echo "Built $PWD/$app"

if [[ "${1:-}" == install ]]; then
    pkill -x Barista && sleep 1 || true
    mkdir -p ~/Applications
    rm -rf ~/Applications/Barista.app
    cp -R "$app" ~/Applications/
    open ~/Applications/Barista.app
    echo "Installed ~/Applications/Barista.app"
fi
