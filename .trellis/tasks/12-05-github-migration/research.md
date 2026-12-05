# Migration evidence

## Source preservation

- Initial checkout: `D:/MyOtherNewProj/netrix`, 91 dirty/untracked status records, main three commits ahead of the former public `azurekiln2333/netrix` remote.
- Target `azurekiln2333/azurekiln-netrix` was an old-name redirect rather than a separately listed repository. A new public repository was created at the requested exact name; the former repository is preserved. The only configured fetch/push remote is now `origin` at the target.
- All application changes were preserved in `ffda1866b4a0e50bacfecde7e834e27b44eebbd3`; Trellis progress and migration planning in `2853e4c`.
- A Git bundle, staged/unstaged binary patches, and both local signing configurations are preserved under `E:/MyNewProjects/Temp/azurekiln-netrix-migration-20261205`. No private file is tracked.
- Read-only audit of 31 initial reachable commits found no AI attribution, signing key/private-key block, populated signing field, or build-artifact path. The original public build profile was unsigned. Signing fields existed only in the uncommitted index/worktree and were removed before publication.
- Current platform configuration is Trellis 0.6.17, including tracked `.trellis/.developer`, Claude, Codex, Pi and shared skill files. Runtime state and build outputs remain ignored.

## Cloud validation

- First PR run `47510041159`, source `079f039`, exposed Flutter 3.50 minimum Gradle 9.3.1 incompatibility with the existing Gradle 8.14 project.
- Official Flutter 3.41.9 tag resolves to `00b0c91f06209d9e4a41f71b7a512d6eb3b9c694`; its dependency checker permits the existing Java 17 / Gradle 8.14 / AGP 8.11.1 / Kotlin 2.2.20 project. CI uses this pin without upgrading app identity or UI.
- The first analyzer result contained 155 informational hints and one warning. `b6b6d38` replaces a redundant `Future<void>.value()` return after synchronous persistence with a plain return. Informational hints remain visible; errors and warnings fail CI.
- Builds, tests, analyzers, dependency installation and package generation run only in GitHub Actions. No local project build/test/analyzer/install or artifact download was performed.

## Shared signing

- Central registry PR 8 merged as `0c29e26fb968661526cd68c10f851092f51e08eb` in private `qflistudio-release`.
- Central PR run `47508141960` and main run `47508503421` passed all three jobs, attempt 1. These verify registration and fixture behavior, not production credentials or product artifact signing.
- Registered slug `netrix`, repository `azurekiln2333/azurekiln-netrix`, OHOS bundle `com.azurekiln.netrix`, profile name `OHOS_PROFILE_NETRIX`. Android application ID remains `com.example.netrix`.
- Central owner and independent names-only `gh secret list` both returned zero configured Secrets. Eleven required names are missing. Production signer equality remains unverified until the credential owner provisions the private service and a hosted signing run verifies fingerprints.
- Source acquisition requires exact-main-SHA successful non-PR attempt-1 artifacts containing an APK plus unsigned HAP and APP, described by `.github/release-artifacts.json`.
