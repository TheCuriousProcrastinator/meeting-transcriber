#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
source "$ROOT/scripts/lib/release-continuity.sh"

OLD_ID="app.meetingtranscriber"
OLD_TEAM="YQXNRF7LG9"
OLD_LEAF="198CEF45F0EDB7E71D83E218C21EA8FE83DB9C7F"
OLD_REQ='identifier "app.meetingtranscriber" and anchor apple generic'

reset_fixture() {
    NEW_ID="$OLD_ID"
    NEW_TEAM="$OLD_TEAM"
    NEW_LEAF="$OLD_LEAF"
    NEW_REQ="$OLD_REQ"
    REQUIREMENT_VALID=1
}

release_bundle_identifier() {
    if [[ "$1" == old ]]; then
        printf '%s\n' "$OLD_ID"
    else
        printf '%s\n' "$NEW_ID"
    fi
}

release_team_identifier() {
    if [[ "$1" == old ]]; then
        printf '%s\n' "$OLD_TEAM"
    else
        printf '%s\n' "$NEW_TEAM"
    fi
}

bundle_signing_cert_sha1() {
    if [[ "$1" == old ]]; then
        printf '%s\n' "$OLD_LEAF"
    else
        printf '%s\n' "$NEW_LEAF"
    fi
}

release_designated_requirement() {
    if [[ "$1" == old ]]; then
        printf '%s\n' "$OLD_REQ"
    else
        printf '%s\n' "$NEW_REQ"
    fi
}

codesign() {
    case " $* " in
        *" -R="*) [[ "$REQUIREMENT_VALID" == 1 ]] ;;
        *) return 0 ;;
    esac
}

expect_refusal() {
    local reason="$1" output
    if output="$(verify_release_continuity old new 2>&1)"; then
        echo "FAIL: $reason was accepted"
        exit 1
    fi

    [[ "$output" == *"$reason"* ]] || {
        echo "FAIL: Unexpected refusal: $output"
        exit 1
    }

    echo "PASS: $reason"
}

reset_fixture
verify_release_continuity old new

reset_fixture
NEW_ID="app.meetingtranscriber.dev"
expect_refusal "Bundle identifier changed"

reset_fixture
NEW_TEAM="AAAAAAAAAA"
expect_refusal "Developer team changed"

reset_fixture
NEW_LEAF="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"
expect_refusal "Signing certificate changed"

reset_fixture
NEW_LEAF=""
expect_refusal "Signing certificate changed"

reset_fixture
NEW_REQ="anchor apple"
expect_refusal "Designated signing requirement changed"

reset_fixture
NEW_REQ=""
expect_refusal "Designated signing requirement changed"

reset_fixture
REQUIREMENT_VALID=0
expect_refusal "Candidate does not satisfy previous release requirement"

echo "ALL CONTINUITY TESTS PASSED"
