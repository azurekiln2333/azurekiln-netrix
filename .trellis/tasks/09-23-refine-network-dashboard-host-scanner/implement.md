# Implementation Plan

1. Baseline the repository and isolate pre-existing dirty files; inspect the
   active Flutter and HarmonyOS toolchains without staging anything.
2. Finish the locale resource boundary and migrate newly touched shell,
   network-card, Me, settings, feedback, website, and scanner strings.
3. Normalize the blue Material 3 theme and explicitly configure NavigationBar
   selected colors for both brightness modes.
4. Refactor the home network card to show all IPv4/IPv6 addresses in two
   horizontally scrollable rows, then add typed snapshot metadata and truthful
   public/subnet/gateway/DNS/MTU capability states.
5. Refactor navigation so the fourth destination is Me; move Settings inside
   it, make card density affect Home/All/Favorites, and add About, version,
   feedback email/copy, and website/browser launch actions.
6. Add the bounded host scanner service, registry definition, result mapping,
   input validation, timeout/concurrency controls, and localized UI text.
7. Add focused service/widget tests and update only the relevant specs if new
   platform limitations or patterns are discovered.
8. Run `dart format lib test`, `flutter analyze --no-fatal-infos`, and
   `flutter test`; perform an OHOS compatibility check where the local toolchain
   supports it.
9. Review the final diff, stage only task-owned files, and create narrow
   conventional commits after the commit plan is confirmed.
