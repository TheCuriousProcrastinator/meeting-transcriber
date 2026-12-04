#!/usr/bin/env bash
# Sourceable SwiftPM packaging and signing helpers.
SPARKLE_ACCOUNT=MeetingTranscriber
SPARKLE_FEED_URL=https://raw.githubusercontent.com/TheCuriousProcrastinator/meeting-transcriber/alex/updates/appcast.xml

sparkle_tool() {
    local spm="$1" tool="$2" path
    path="$(find "$spm/.build/artifacts" -type f -name "$tool" -print -quit)"
    [[ -n "$path" && -x "$path" ]] || { echo "Missing Sparkle tool: $tool" >&2; return 1; }
    printf '%s\n' "$path"
}

sparkle_framework() {
    local spm="$1" path
    path="$(find "$spm/.build/artifacts" -type d -name Sparkle.framework -print -quit)"
    [[ -n "$path" && -f "$path/Versions/B/Sparkle" ]] || { echo 'Missing Sparkle.framework' >&2; return 1; }
    printf '%s\n' "$path"
}

sparkle_build_number() {
    python3 - "$1" <<'PY'
import re,sys
assert re.fullmatch(r'\d+\.\d+\.\d+',sys.argv[1]), 'Expected numeric release version'
a,b,c=map(int,sys.argv[1].split('.'))
assert b<100 and c<100, 'Version exceeds build numbering scheme'
n=a*10000+b*100+c
assert n>1, 'Sparkle build must exceed legacy build 1'
print(n)
PY
}

install_sparkle() {
    local spm="$1" app="$2" framework
    framework="$(sparkle_framework "$spm")"
    mkdir -p "$app/Contents/Frameworks"
    rm -rf "$app/Contents/Frameworks/Sparkle.framework"
    ditto "$framework" "$app/Contents/Frameworks/Sparkle.framework"
    otool -L "$app/Contents/MacOS/MeetingTranscriber" | grep -F '@rpath/Sparkle.framework/'
}

configure_sparkle_bundle() {
    local app="$1" version="$2" mode="$3" feed build
    build="$(sparkle_build_number "$version")"
    feed="$SPARKLE_FEED_URL"
    if [[ "$mode" == development ]]; then
        mkdir -p "$app/Contents/Resources"
        local root
        root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
        cp "$root/updates/development-appcast.xml" "$app/Contents/Resources/development-appcast.xml"
        feed="$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).resolve().as_uri())' "$app/Contents/Resources/development-appcast.xml")"
    fi
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $build" "$app/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :SUFeedURL $feed" "$app/Contents/Info.plist"
}

strip_sparkle_configuration() {
    local key
    for key in SUFeedURL SUPublicEDKey SUEnableAutomaticChecks SUAllowsAutomaticUpdates SUVerifyUpdateBeforeExtraction SURequireSignedFeed; do
        /usr/libexec/PlistBuddy -c "Delete :$key" "$1/Contents/Info.plist"
    done
}

sign_sparkle() {
    local app="$1" identity="$2" mode="$3"
    shift 3
    local fw="$app/Contents/Frameworks/Sparkle.framework" helper
    local -a flags=(--force --sign "$identity" --options runtime)
    if [[ "$mode" == production ]]; then flags+=(--timestamp); else flags+=(--timestamp=none); fi
    if [[ "$#" -gt 0 ]]; then flags+=("$@"); fi
    for helper in "$fw/Versions/B/XPCServices/Installer.xpc" "$fw/Versions/B/Autoupdate" "$fw/Versions/B/Updater.app"; do
        [[ -e "$helper" ]] || { echo "Missing Sparkle helper: $helper" >&2; return 1; }
        codesign "${flags[@]}" "$helper"
    done
    if [[ -e "$fw/Versions/B/XPCServices/Downloader.xpc" ]]; then
        codesign "${flags[@]}" --preserve-metadata=entitlements "$fw/Versions/B/XPCServices/Downloader.xpc"
    fi
    codesign "${flags[@]}" "$fw"
    codesign --verify --deep --strict "$fw"
}
