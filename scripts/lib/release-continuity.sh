#!/usr/bin/env bash

# The first notarized custom-fork release is our signing baseline.
# Changing this baseline requires a deliberate certificate migration.
CONTINUITY_BASELINE_URL="https://github.com/TheCuriousProcrastinator/meeting-transcriber/releases/download/v0.8.7/MeetingTranscriber-0.8.7.dmg"
CONTINUITY_BASELINE_SHA256="ce8d332742bb49c4f24670cc0c7aa42f2071a71fe2bb419d477918cd547319ef"
CONTINUITY_BUNDLE_ID="app.meetingtranscriber"

continuity_fail() {
    echo "STOP: Signing continuity: $*" >&2
    return 1
}

release_bundle_identifier() {
    /usr/libexec/PlistBuddy \
        -c 'Print :CFBundleIdentifier' "$1/Contents/Info.plist"
}

release_team_identifier() {
    local description
    description="$(codesign -dvvv "$1" 2>&1)" || return 1
    printf '%s\n' "$description" |
        sed -n 's/^TeamIdentifier=//p'
}

release_designated_requirement() {
    local description
    description="$(codesign -d -r- "$1" 2>&1)" || return 1
    printf '%s\n' "$description" |
        sed -nE 's/^[[:space:]#]*designated[[:space:]]*=>[[:space:]]*//p'
}

verify_release_continuity() {
    local previous="$1" candidate="$2"
    local old_id new_id old_team new_team
    local old_leaf new_leaf old_req new_req

    codesign --verify --deep --strict "$previous" || {
        continuity_fail "Baseline signature is invalid"
        return 1
    }

    codesign --verify --deep --strict "$candidate" || {
        continuity_fail "Candidate signature is invalid"
        return 1
    }

    old_id="$(release_bundle_identifier "$previous")" || return 1
    new_id="$(release_bundle_identifier "$candidate")" || return 1

    if [[ "$old_id" != "$CONTINUITY_BUNDLE_ID" ||
          "$new_id" != "$old_id" ]]; then
        continuity_fail "Bundle identifier changed"
        return 1
    fi

    old_team="$(release_team_identifier "$previous")" || return 1
    new_team="$(release_team_identifier "$candidate")" || return 1

    if [[ ! "$old_team" =~ ^[A-Z0-9]{10}$ ||
          "$new_team" != "$old_team" ]]; then
        continuity_fail "Developer team changed or is unavailable"
        return 1
    fi

    old_leaf="$(bundle_signing_cert_sha1 "$previous")" || return 1
    new_leaf="$(bundle_signing_cert_sha1 "$candidate")" || return 1

    if [[ ! "$old_leaf" =~ ^[A-F0-9]{40}$ ||
          "$new_leaf" != "$old_leaf" ]]; then
        continuity_fail "Signing certificate changed or is unavailable"
        return 1
    fi

    old_req="$(release_designated_requirement "$previous")" || return 1
    new_req="$(release_designated_requirement "$candidate")" || return 1

    if [[ -z "$old_req" || "$old_req" != "$new_req" ]]; then
        continuity_fail "Designated signing requirement changed"
        return 1
    fi

    codesign --verify --strict -R="$old_req" "$candidate" || {
        continuity_fail "Candidate does not satisfy previous release requirement"
        return 1
    }

    echo "SIGNING CONTINUITY VERIFIED"
    echo "  Bundle identifier: $new_id"
    echo "  Developer team: $new_team"
    echo "  Certificate: $new_leaf"
    echo "  Designated requirement: unchanged"
}

verify_published_release_continuity() (
    set -euo pipefail

    local candidate="$1"
    local work mount actual
    local mounted=0

    mkdir -p "$HOME/Desktop/tmp"
    work="$(mktemp -d "$HOME/Desktop/tmp/MeetingTranscriber-continuity-XXXXXX")"
    mount="$work/mount"
    mkdir "$mount"

    cleanup() {
        local status=$?
        if [[ "$mounted" == 1 ]]; then
            if ! hdiutil detach "$mount" >/dev/null; then
                echo "Could not detach baseline DMG: $mount" >&2
                exit 1
            fi
        fi
        rm -rf -- "$work"
        exit "$status"
    }

    trap cleanup EXIT

    echo "Downloading verified signing baseline v0.8.7..."

    curl --fail --location --silent --show-error --retry 2 \
        "$CONTINUITY_BASELINE_URL" \
        -o "$work/baseline.dmg"

    actual="$(shasum -a 256 "$work/baseline.dmg" | awk '{print $1}')"

    if [[ "$actual" != "$CONTINUITY_BASELINE_SHA256" ]]; then
        continuity_fail "Published baseline checksum mismatch"
        exit 1
    fi

    hdiutil attach "$work/baseline.dmg" \
        -readonly -nobrowse -mountpoint "$mount" >/dev/null

    mounted=1

    verify_release_continuity \
        "$mount/MeetingTranscriber.app" "$candidate"
)
