# Development and release operations

This guide is for Netrix maintainers. It covers the repository layout, the hosted
validation contract, and signing and release operations.

## Repository layout

- `lib/`, `test/` — Flutter application source and tests.
- `android/`, `ios/`, `linux/`, `macos/`, `web/`, `windows/` — Flutter platform projects.
- `netrix_ohos/` — the HarmonyOS (DevEco) project. Flutter OHOS tooling expects the
  platform project at `./ohos`, so `tool/ohos_flutter.ps1` creates a temporary
  compatibility junction for the duration of a command. The junction is local and
  ignored by Git; `netrix_ohos` remains the real project directory.
- `.github/workflows/` — hosted validation and packaging workflows.

## Validation

All builds, tests, analyzers, dependency restores and packaging run on
GitHub-hosted runners. Do not run them on a workstation. Read results with the
GitHub CLI:

```powershell
gh run list --branch main
gh run view <run-id> --log-failed
```

Every validation workflow runs on `pull_request`, so a change is verified before
merge. Merge only after every job on the pull request succeeds, then confirm that
the latest `main` commit is green across all workflows.

Only `main` is kept as a long-lived branch. After a branch merges, delete the local
and remote branch and move any temporary worktree into
`E:/MyNewProjects/Temp/ARecyclerBin/`.

## OHOS signing configuration

`netrix_ohos/build-profile.json5` is portable and carries no signing material:

```json5
"signingConfigs": [],
```

The `default` product sets `compatibleSdkVersion`, `targetSdkVersion` and
`runtimeOS` only, and names no `signingConfig`. The app identity lives in
`netrix_ohos/AppScope/app.json5` (`bundleName` = `com.azurekiln.netrix`) and is
independent of signing.

Local signing keys, certificates and release profiles stay outside version
control. `netrix_ohos/.gitignore` excludes `*.p12`, `*.cer`, `*.p7b`, `*.jks`,
`*.keystore`, `signing/` and `build-profile.local.json5`. Existing machine signing
configuration is preserved outside the checkout. Signing and packaging run only
on GitHub-hosted runners.

Cloud artifacts from this repository are unsigned or debug-signed. Production
signing never happens here.

## Production signing service

Release packages are signed by the private central service
`azurekiln2333/qflistudio-release`, whose workflow uses the same shared OHOS key
and certificate configuration for registered products:

- `OHOS_P12_BASE64` — shared signing keystore.
- `OHOS_CERT_BASE64` — shared signing certificate.
- `OHOS_KEYSTORE_PASSWORD`, `OHOS_KEY_ALIAS`, `OHOS_KEY_PASSWORD` — shared credentials.
- `OHOS_PROFILE_NETRIX` — the AppGallery release profile for this product only.

Netrix uses that shared configuration and its own product profile. The bundle
name must match between `AppScope/app.json5`, the registered product entry, and
the release profile. Android retains application ID `com.example.netrix`.

On 2026-12-05 the central service owner reported that none of the eleven required
secret names were provisioned: four Android credentials, five OHOS credentials,
`RELEASE_GH_TOKEN`, and `OHOS_PROFILE_NETRIX`. Production signing and certificate
fingerprint equality are therefore unverified. The credential owner provisions
the private service; a successful hosted signing run must establish the actual
signer fingerprints before a signed release is claimed.

The central service acquires source artifacts from this repository's completed,
successful workflow runs and requires `.github/release-artifacts.json` on the
pinned branch. That manifest names the workflow, artifact pattern, package
patterns, and the Android application ID plus OHOS bundle name.

Packages signed with an AppGallery release profile cannot be sideloaded to a
device.

Do not place signing keys or profiles in this repository, caches, workflow
artifacts or release assets. The central service writes credentials to the
runner's temporary directory with restrictive permissions and removes them in an
`always()` step.

## Acceptance records

Record hosted run IDs, immutable source revisions, job conclusions, artifact
checksums and any signing limitations in the active Trellis task. A conclusion
about a build or package applies to the exact revision and run it names.
