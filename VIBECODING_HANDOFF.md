# Meeting Transcriber Vibe Coding Handoff

## Pending development scope - startup update check (December 6, 2026)

- Custom published v0.8.9 and alex branch use Sparkle via app/MeetingTranscriber/Sources/NativeUpdater.swift; start(appState:) starts the controller and synchronizes preferences, then resetUpdateCycleAfterShortDelay schedules the cycle. No explicit immediate background check is present. Default main uses a different periodic-check implementation; do not modify upstream main for this custom-release fix.
- Scope: NativeUpdater.start(appState:) on alex, after synchronizing preferences, consider one silent preference-gated background check if eligible and no check/install session is active. Do not change automatic download behavior (currently false), .dev exclusion, prerelease channels, manual check or existing App Store path.
- Preserve recording, processing, pending jobs and naming safeguards, install lock, postponed relaunch, queue integrity and resume-watching behavior. Do not automatically install/relaunch during a meeting or active work. Test existing UpdateChecker, RPC update status, watch-loop and install-policy regressions, including blocked installation during active work.
- Target behavior: perform one silent background update check on each cold launch only when automatic checks are enabled; do not show an up-to-date or network-error dialog for a routine background check. Keep the existing manual check and normal Sparkle scheduling, and preserve download/install preferences.
- Before editing, fetch and reconcile this documentation-only handoff, verify the actual local branch/HEAD and preserve unrelated changes. Inspect the exact Sparkle API/lifecycle, avoid concurrent or duplicate checks, and verify the check actually starts (not just a changed timestamp).
- Validate exact changes on Alex's Mac: existing local builds and regression suites; fresh development app launched; enabled and disabled preference paths; current-version silent behavior; manual menu check; controlled newer-version discovery without installing a production update into a QA bundle. Record any deferred manual validation accurately. No automatic GitHub Actions. Commit/push only after required local automated validation; release only when authorized.
- Status: scoped only; no code change, build or release performed.


## Publish/release command - standing authorization (2026-10-13)

- When the user says "publish", "release", "make update", or equivalent, treat that statement as standing authorization to complete the full validated local release and publication workflow. Do not ask for additional publication consent or confirmation.
- Never create Terminal scripts that ask the user to type "PASS", "YES", or another validation or confirmation keyword before publishing. Never introduce case-sensitive validation gates. A user statement such as "pass", "passed", "works", or equivalent is an explicit confirmation of the corresponding manual tests, regardless of capitalization.
- If the exact source change has already passed required local build/tests and the user confirmed required manual verification, proceed immediately with committing the exact tested source, handoff update, release build/signing/packaging, GitHub releases, Sparkle appcast publication, and live verification. Do not ask the user to repeat validation.
- Keep the non-negotiable local validation gate: do not publish unvalidated executable/build-affecting changes. If required validation genuinely has not happened, stop and explain that blocker, with the minimum required local test instructions; do not pretend validation passed.
- Stop only for real blockers such as missing local validation, failed build/test, unsafe working tree, missing signing credentials, or a failed release step. Do not create arbitrary pauses, keyword prompts, or extra approvals. Do not run GitHub Actions automatically.
- If local Mac access is unavailable, supply one copy-pasteable, **noninteractive** Terminal block to carry out already-authorized release actions in the exact validated Mac checkout. Use existing credentials/keychain without inventing confirmation prompts. If genuine credentials or macOS prompts are unavoidable, report them as blockers, not additional publication-approval requests.
- This rule takes precedence over older handoff wording that might suggest an additional user confirmation after validation. It does not override mandatory validation or source-of-truth checks.


## Shared Vibe Coding workflow rules (2026-10-08)

### Documentation-only handoff exception
- When the user explicitly requests a documentation-only update, ChatGPT may edit the existing root `VIBECODING_HANDOFF.md` directly through GitHub without requiring a Mac build or a local checkout step.
- First inspect the actual repository, target branch, and existing handoff. Change only the handoff, preserve historical project context, and verify the resulting GitHub file and commit. Do not use this exception for application code, tests, scripts, configuration, workflows, version/build changes, release assets, or other build-affecting files.
- Before the next local development change, fetch the remote branch and reconcile the updated handoff with the local checkout. Never overwrite or silently reset unrelated local changes.
- The normal rule remains: validate the exact executable/build-affecting changes in the real Mac checkout before committing or pushing those changes. Include a current handoff with every meaningful validated development commit.

### Temporary worktrees, releases, and logs
- Create temporary Git worktrees under `/Users/alex/Desktop/tmp/<project>-...` using a project-specific name.
- Put release working folders, temporary release artifacts, staging directories, and build/release logs under `/Users/alex/Desktop/tmp/<project>-release-...`.
- Do not create disposable worktrees inside `/Users/alex/Documents/Vibe Coding`.
- Do not place release artifacts or logs directly on the Desktop root.
- After a successful verified release, remove temporary worktrees and temporary release artifacts when safe. Do not remove active worktrees, uncommitted work, published assets, or permanent project files.
- Retain failure logs only when useful for debugging; remove unnecessary temporary logs.
- These instructions govern future operations and take precedence over historical temporary-path examples elsewhere in this handoff.

### Low-overhead development defaults
- Use ChatGPT plus GitHub inspection and Mac-local Terminal scripts by default; do not use Codex, ChatGPT Work, separately billed API agents, or GitHub Actions runners unless explicitly requested.
- Prefer existing project scripts. Give one local command block to apply, build, test, and launch an executable change, then a separate commit/push block only after required validation is confirmed.
- Documentation-only updates under the exception above do not require a rebuild.

## Project

Meeting Transcriber is a local-first macOS menu-bar app for recording meeting audio, transcribing locally with WhisperKit or Parakeet, diarizing speakers, and generating Markdown meeting protocols.

## Repository and release state

- Repository: `TheCuriousProcrastinator/meeting-transcriber`
- Local checkout created for this migration: `/Users/alex/Documents/Vibe Coding/MeetingTranscriber`
- Default branch: `main`
- `main` policy-migration baseline: `c716a52958981a7a5ab14d2167a9dbdcbe82ef6f`
- Custom development/release branch: `alex`
- `alex` policy-migration baseline: `89c02d1c637bb200063c10b3058478a7ecdddf09`
- Latest custom published release verified during migration: `v0.8.6`
- `v0.8.6` targets `89c02d1c637bb200063c10b3058478a7ecdddf09`.
- The `VERSION` value on `main` is not sufficient by itself to identify the latest custom published release.

## Architecture

- Swift macOS app: `app/MeetingTranscriber`
- Swift package: `app/MeetingTranscriber/Package.swift`
- App sources: `app/MeetingTranscriber/Sources`
- Tests: `app/MeetingTranscriber/Tests`
- AudioTap support: `tools/audiotap`
- Development build and launch: `scripts/run_app.sh`
- Distribution build: `scripts/build_release.sh`
- GitHub workflows: `.github/workflows`

## Authoritative development workflow

The user's actual Mac is authoritative for development and release validation.

Before any normal development GitHub write:

- fetch the relevant remote branch
- verify the expected branch and HEAD
- inspect local status
- preserve unrelated local work
- validate the exact changed files locally
- use the project's local build/test process
- for UI and behavioral changes, leave the fresh development build running and wait for explicit user PASS when manual verification is required

Only the exact locally validated files may be committed and pushed.

## GitHub Actions policy

GitHub Actions must never run automatically.

All 18 workflow files under `.github/workflows` are intentionally manual-only through `workflow_dispatch`.

Automatic Actions are disabled for:

- branch pushes
- pull requests
- release/version tags
- schedules
- Dependabot activity
- PR labels
- Pages changes
- every other repository event

Actions may run only when explicitly requested by the user as optional clean-environment verification.

Several retained workflows were originally designed around event-specific context. Some may skip or be unsuitable when manually dispatched. Do not restore automatic triggers to make them run.

## Release policy

Normal release validation and artifact creation happens locally.

`scripts/build_release.sh` remains the local distribution build path.

A release must not depend on push-triggered or tag-triggered GitHub Actions.

GitHub remains the host for committed source/history, branches, tags, releases, and downloadable assets.

At the 2026-10-02 migration audit, the `TheCuriousProcrastinator/meeting-transcriber` repository had no active GitHub repository rulesets. `.github/tag-ruleset.json` is upstream-oriented, and `scripts/configure-tag-ruleset.sh` defaults to `pasrom/meeting-transcriber`. Do not apply that required-status-check ruleset to this fork while the manual-only policy is active.

GitHub does not back up signing identities/private keys, Keychain credentials, local secrets, ignored files, or uncommitted work.

## 2026-10-02 policy migration scope

This migration changes only:

- trigger declarations in the 18 existing `.github/workflows` files
- `AGENTS.md`
- `CLAUDE.md`
- `.claude/skills/distribution/SKILL.md`
- `VIBECODING_HANDOFF.md`

It does not change app source, tests, `VERSION`, build scripts, release artifacts, or runtime behavior.

The same workflow policy is intentionally applied to both `main` and `alex`.

## Next development task

After the policy migration is committed to both `main` and `alex`, resume development from the branch appropriate to the task. Verify current repository state first and preserve unrelated work.

## 2026-12-04 - v0.8.7

Development/release branch: alex.

Changes:
- Refresh watched application selections during idle polling.
- Enable or disable FaceTime and other meeting detectors without restarting watching.
- Preserve active recording liveness when detection preferences change.
- Make watcher initialization tests independent of macOS permission dialogs.
- Redirect update checking and download links to the custom fork.

Validation:
- Previous combined local validation: 353 tests passed, zero failures.
- Release-version regression tests and development build passed locally.
- Manual FaceTime and live update UI verification remain outstanding.
- Existing startup-test actor isolation warnings are non-blocking.
- Without an appropriate provisioning profile, time-sensitive notifications
  cannot bypass Focus.

Distribution:
- Use locally built, signed and notarized DMG.
- Preserve the existing release bundle identifier.
- GitHub Actions remain manual-only.
- Custom updates are served through this fork's GitHub Releases API.
- Release publication verification is recorded separately below.

### Verified publication

- Latest published release: v0.8.7
- Build: 1
- Release commit: 45bf80ffa9b3c3196998910ebde36728a04a1b6f
- DMG SHA256: ce8d332742bb49c4f24670cc0c7aa42f2071a71fe2bb419d477918cd547319ef
- Developer ID signature, notarization, stapling and Gatekeeper verified.
- Published DMG downloaded and checksum matched.
- Latest-release API returns v0.8.7.
- Manual validation remains outstanding.
- No GitHub Actions dispatched.

## 2026-12-04 - Development after v0.8.7

Branch: alex.
Published version remains v0.8.7, build 1.
Target next release: v0.8.8.

### Implemented
- Check for Updates directly in the menu-bar dropdown.
- Display checking, up-to-date, available-update and error states.
- Respect the existing pre-release preference.
- Preserve the custom fork update channel.
- Signing continuity gate using the published v0.8.7 DMG
  and its pinned SHA-256 checksum.
- Reject changes to the production bundle identifier,
  Developer Team ID, signing certificate or designated requirement.
- Verify the candidate satisfies the baseline signing requirement.
- Integrate continuity verification into the signed release
  build and release verification workflow.

### Local validation
- 115 automated app tests passed, zero failures.
- All 29 signing and continuity regression cases passed.
- Development and production candidate builds succeeded.
- Real signed production candidate passed comparison
  against the published v0.8.7 baseline.
- Development bundle correctly rejected as a production update.
- Development app launched successfully.

### Signing baseline
- Bundle: app.meetingtranscriber
- Team: YQXNRF7LG9
- Certificate: 198CEF45F0EDB7E71D83E218C21EA8FE83DB9C7F
- Certificate changes require an explicit migration.
- Always run the continuity gate on the final signed artifact
  before publication, including manual notarization workflows.

### Outstanding
- Manual dropdown interaction verification.
- Verify permission retention during the v0.8.7 to v0.8.8 update.
- Existing Focus notification limitation remains unchanged.
- Existing startup test actor-isolation warnings remain.
- Upstream reliability fixes remain pending.
- Skip optional upstream feature expansion.
- GitHub Actions remain manual-only.

## v0.8.8 release preparation

- Menu-bar update checking and signing continuity protection.
- Release-version app regression tests passed.
- Signing regression tests passed.
- Development build passed.
- Production signing and publication verification recorded after release.
- Manual update and permission-retention testing outstanding.

### Verified v0.8.8 publication

- Version: 0.8.8
- Build: 1
- Tag: v0.8.8
- Release commit: 25803d5af6bda949c2fead9b3c7fef4417a491ce
- SHA256: bd82034631aeb63178c663e70ecbcae5899c625fa97d221e65062e95ff4c20c5
- Signing continuity verified against published v0.8.7.
- Notarization, stapling and Gatekeeper verification passed.
- Published DMG downloaded and checksum matched.
- Latest-release API verified.
- Manual permission retention and dropdown testing outstanding.
- Existing Focus notification limitation remains unchanged.
- No GitHub Actions dispatched.
- Next: upstream recording reliability improvements.

## v0.8.9 - Native Sparkle updates

- Sparkle 2.10.1 via SwiftPM; native check, download, install and relaunch.
- Automatic checks, user-approved installation, separate development feed.
- Dedicated Keychain EdDSA key and signed appcast; preserve signing continuity.
- Defer installation during recording and processing; resume watching on relaunch.
- Sparkle build numbering begins at 809 and increases with version.
- 378 automated app tests passed twice, including the release-version run.
- Signing and continuity regression tests passed; development build verified.
- Initial release build stopped on a read-only copied Sparkle license. Normalized
  the source and generated copy owner-write mode; license contents unchanged.
- App Store runtime and end-to-end Sparkle installation remain untested.
- Manual permission-retention verification remains outstanding.
- Existing Focus notification limitation remains unchanged.
- GitHub Actions remain manual-only.
- Sparkle's upstream license contains original trailing whitespace. Verified
  the entire license byte-for-byte against the pinned Sparkle checkout and
  excluded only trailing end-of-line whitespace in that file from Git's check.

### Verified v0.8.9 publication

- Version: 0.8.9
- Build: 809
- Tag: v0.8.9
- Release commit: ce63487f568b36487064cf3554f053430a2ed64d
- DMG SHA256: 9d289ab60d0849a150d0ff7f74ac7b11350b283b75a14455d82a5858b14d2673
- Final distributed app signing continuity, notarization, stapling and Gatekeeper verified.
- Published DMG downloaded and checksum matched.
- Signed live Sparkle feed verified: https://raw.githubusercontent.com/TheCuriousProcrastinator/meeting-transcriber/alex/updates/appcast.xml
- Install v0.8.9 manually once to migrate from v0.8.8.
- First real in-app installation and permission-retention test planned for v0.8.10.
- No GitHub Actions dispatched by this release script.
