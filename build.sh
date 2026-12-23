#!/bin/bash
# ./build.sh          build build/Barista.app
# ./build.sh test     build and run the tests
# ./build.sh dmg      build build/Barista-<version>.dmg to share (Apple Silicon)
# ./build.sh install  build, copy to /Applications and launch
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
flags=(-O -swift-version 5 -target arm64-apple-macos13.0 -module-cache-path build/cache)

if [[ "${1:-}" == test ]]; then
    swiftc "${flags[@]}" Sources/{KeepAwake,MugIcon,MenuController}.swift Tests/main.swift -o build/tests
    exec build/tests "${@:2}"
fi

icon=build/AppIcon.icns
if [[ ! -f $icon || Tools/AppIcon.swift -nt $icon || Sources/MugIcon.swift -nt $icon ]]; then
    rm -rf build/AppIcon.iconset
    mkdir build/AppIcon.iconset
    swiftc "${flags[@]}" -parse-as-library Tools/AppIcon.swift Sources/MugIcon.swift -o build/appicon
    build/appicon build/AppIcon.iconset
    iconutil --convert icns --output "$icon" build/AppIcon.iconset
fi

app=build/Barista.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$icon" "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
swiftc "${flags[@]}" Sources/*.swift -o "$app/Contents/MacOS/Barista"
codesign --force --sign - "$app"
echo "Built $PWD/$app"

if [[ "${1:-}" == dmg ]]; then
    version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
    dmg=build/Barista-$version.dmg
    rm -rf build/dmg
    mkdir build/dmg
    cp -R "$app" "Read me first.txt" build/dmg/
    ln -s /Applications build/dmg/Applications
    hdiutil create -quiet -ov -volname Barista -srcfolder build/dmg -format UDZO "$dmg"
    echo "Built $PWD/$dmg"
fi

if [[ "${1:-}" == install ]]; then
    pkill -x Barista && sleep 1 || true
    rm -rf /Applications/Barista.app
    cp -R "$app" /Applications/
    open /Applications/Barista.app
    echo "Installed /Applications/Barista.app"
fi
