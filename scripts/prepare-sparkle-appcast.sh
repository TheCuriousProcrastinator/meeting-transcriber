#!/usr/bin/env bash
# Prepare, but do not publish, a feed for a final notarized DMG.
# Run this before publishing the asset; publish the feed only after the asset
# has been uploaded and its downloaded checksum verified.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
source scripts/lib/sparkle.sh
SPM="$ROOT/app/MeetingTranscriber"
DMG="${1:?Usage: prepare-sparkle-appcast.sh <final-dmg> <version> <output-xml>}"
VERSION="${2:?Missing version}"
OUT="${3:?Missing output path}"
[[ "$(basename "$DMG")" == "MeetingTranscriber-$VERSION.dmg" ]]
[[ -f "$DMG" && "$OUT" == *.xml ]]
BUILD="$(sparkle_build_number "$VERSION")"
GEN="$(sparkle_tool "$SPM" generate_keys)"
SIGN="$(sparkle_tool "$SPM" sign_update)"
KEY="$("$GEN" --account "$SPARKLE_ACCOUNT" -p)"
xcrun stapler validate "$DMG"
hdiutil verify "$DMG"
MOUNT="$(mktemp -d)"
MOUNTED=0
cleanup() {
    if [[ "$MOUNTED" == 1 ]]; then hdiutil detach "$MOUNT" >/dev/null || return 1; fi
    rmdir "$MOUNT"
}
trap cleanup EXIT
hdiutil attach "$DMG" -readonly -nobrowse -mountpoint "$MOUNT" >/dev/null
MOUNTED=1
APP="$MOUNT/MeetingTranscriber.app"
PLIST="$APP/Contents/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")" == "$VERSION" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")" == "$BUILD" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' "$PLIST")" == "$KEY" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$PLIST")" == "$SPARKLE_FEED_URL" ]]
bash scripts/release-signing-gate.sh verify "$APP"
xcrun stapler validate "$APP"
spctl --assess --type execute --verbose=2 "$APP"
SIG="$("$SIGN" --account "$SPARKLE_ACCOUNT" -p "$DMG")"
"$SIGN" --account "$SPARKLE_ACCOUNT" --verify "$DMG" "$SIG"
python3 - "$VERSION" "$BUILD" "$DMG" "$SIG" "$OUT" <<'PY'
import base64,sys,xml.etree.ElementTree as E
from pathlib import Path
from email.utils import formatdate
v,b,dmg,sig,out=sys.argv[1:]
assert len(base64.b64decode(sig,validate=True))==64
ns='http://www.andymatuschak.org/xml-namespaces/sparkle'
E.register_namespace('sparkle',ns)
r=E.Element('rss',version='2.0');c=E.SubElement(r,'channel');E.SubElement(c,'title').text='MeetingTranscriber updates'
i=E.SubElement(c,'item');E.SubElement(i,'title').text='MeetingTranscriber '+v
E.SubElement(i,'pubDate').text=formatdate(usegmt=True)
E.SubElement(i,f'{{{ns}}}version').text=b
E.SubElement(i,f'{{{ns}}}shortVersionString').text=v
E.SubElement(i,f'{{{ns}}}minimumSystemVersion').text='14.0'
E.SubElement(i,'link').text=f'https://github.com/TheCuriousProcrastinator/meeting-transcriber/releases/tag/v{v}'
E.SubElement(i,'description').text=f'MeetingTranscriber {v}. See release notes at the linked GitHub release.'
E.SubElement(i,'enclosure',{'url':f'https://github.com/TheCuriousProcrastinator/meeting-transcriber/releases/download/v{v}/MeetingTranscriber-{v}.dmg','length':str(Path(dmg).stat().st_size),'type':'application/octet-stream',f'{{{ns}}}edSignature':sig})
E.indent(r,space='  ')
E.ElementTree(r).write(out,encoding='utf-8',xml_declaration=True)
PY
"$SIGN" --account "$SPARKLE_ACCOUNT" "$OUT"
"$SIGN" --account "$SPARKLE_ACCOUNT" --verify "$OUT"
echo "Signed appcast prepared: $OUT (not published)"
