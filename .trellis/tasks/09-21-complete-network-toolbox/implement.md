# Implementation Plan: Complete Material 3 Network Toolbox

## Ordered work

1. Inspect and preserve unrelated worktree changes; establish the final file
   boundary and task context.
2. Replace broken core contracts with typed tool inputs/results and shared
   validation helpers.
3. Implement and test pure address/text services: IPv4/CIDR, JSON, Base64,
   URL, Hex, digest, and JWT decoding.
4. Implement bounded network services: TCP reachability/scan, DNS/DoH,
   HTTP, WebSocket, public IP, and local interfaces.
5. Build the Material 3 registry, responsive home screen, generic tool form,
   result panels, theme mode control, loading/error/empty states, and tool
   registrations.
6. Replace the default counter test with unit and widget coverage.
7. Rewrite README in three language sections and document platform/privacy
   boundaries.
8. Run `dart format`, `flutter analyze`, and `flutter test`; fix findings.
9. Review all changed paths against this PRD and specs, update relevant Trellis
   frontend guidance if the implementation establishes real conventions, and
   create logical standard Git commits without staging unrelated files.

## Validation commands

```powershell
dart format lib test
flutter analyze
flutter test
```

Optional platform smoke checks should be run only when the required SDK is
available; lack of a platform SDK must be reported separately from Dart test
results.

## Risk points and rollback

- The current core files are syntactically incomplete; compile errors may hide
  additional issues until the contract batch lands.
- Network behavior must be tested with invalid input and offline/failing
  endpoints, not only successful internet calls.
- Keep each batch small enough that a failed check can be corrected without
  including unrelated platform configuration changes.
