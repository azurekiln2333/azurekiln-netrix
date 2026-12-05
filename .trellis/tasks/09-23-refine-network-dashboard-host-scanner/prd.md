# Refine Netrix network dashboard and add host scanner

## Goal

Complete the accumulated Netrix product requests in one traceable task: keep
the existing persisted toolbox state usable, make the home network summary
readable and truthful, reorganize the fourth destination into a Me page, add
real locale resources, expose useful network metadata, and add a bounded host
scanner without turning the app into an unrestricted reconnaissance tool.

## Requirements

### Repository and state hygiene

- Keep `.gitignore` scoped to this project so files outside the repository are
  never staged.
- Remove only confirmed project-local temporary artifacts such as `main.txt`;
  do not delete unknown user files or unrelated dirty files.
- Preserve JSON/native persistence for recent tools, favorites, theme mode, and
  card density across launches, including the HarmonyOS storage path.
- Keep future commits conventional, narrow, and free of unrelated staged files.

### Theme and shell

- Use an unmistakable blue Material 3 palette across light and dark themes.
- Explicitly style the bottom navigation selected indicator, icon, and label so
  no purple default token remains visible.
- Keep the existing home/all/favorites navigation behavior and the removed
  upper-right theme toggle behavior.

### Home network summary

- Keep the network summary as a restrained home section, not a large nested
  dashboard card.
- Group local addresses by network interface. Every interface gets its own
  block with exactly two address rows: that interface's IPv4 addresses on one
  row and that interface's IPv6 addresses on the next row. Never merge
  addresses from different interfaces.
- Each interface address row must be horizontally scrollable and must not
  silently truncate the address list with an ellipsis.
- Show real public IP, local subnet/prefix, gateway, DNS, and MTU values when
  the current platform exposes them. Show a localized unavailable/source state
  when a value cannot be read; never insert sample values.
- Public IP must identify that it comes from an external service. Local network
  values must identify their interface or platform source where relevant.
- Keep loading, retry, empty, partial, and error states visible and usable.

### Localization

- Replace the temporary `isEnglish` branching with locale-keyed resources and a
  `LocalizationsDelegate`/resource catalog boundary.
- Support at least Simplified Chinese, Traditional Chinese, English, Japanese,
  and Korean for shell, network summary, Me page, settings, feedback, and new
  scanner strings.
- New user-facing strings must come from localization resources rather than
  inline widget literals. Protocol names such as IPv4/IPv6 may remain literal.
- Locale selection follows the system locale with a deterministic fallback.

### Me page and settings

- Change the fourth bottom destination from Settings to Me.
- Put a clear Settings action inside Me; settings remain usable without a
  separate bottom destination.
- Make the persisted tool-list density apply consistently to Home previews,
  All tools, and Favorites.
- Add an About/version card using the package version (`1.0.0+1`) as its source.
- Add the localized line `Copyright © 2026 Azurekiln` to the About card,
  using the package vendor and current project year rather than placeholder
  text.
- Add a feedback card showing `azurekiln@foxmail.com`, with a copy action.
- Add the website `https://suanxiwanjie.cn` with a button that opens the system
  browser; provide a clear failure/fallback state if the platform cannot open
  external URLs.

### Host scanner

- Add a new host-scanning tool for bounded private IPv4 CIDR ranges.
- Accept a CIDR and a bounded TCP port list used for reachability probes; make
  the default behavior clear that this is TCP probing, not ICMP ping.
- Cap the generated host count at 256, cap ports and concurrency, use explicit
  timeouts, and stop work cleanly on cancellation/navigation.
- Return structured results with reachable host, tested port, latency, and
  failure/unknown state; do not claim that an unprobed host is offline.
- Reject public/unbounded ranges or oversized input before starting work.
- Keep the feature diagnostic and user-initiated: no stealth, credential
  testing, exploit behavior, packet capture, or background scanning.

## Acceptance Criteria

- [ ] Project-local ignore rules prevent outside files and known temporary files
      from entering a staged diff; unrelated dirty files remain untouched.
- [ ] `flutter test` passes, including tests for locale lookup, persisted state,
      address grouping/scrollable rendering, network metadata fallbacks, and
      host scanner limits/results.
- [ ] `flutter analyze --no-fatal-infos` completes with no errors.
- [ ] Light and dark screenshots or widget assertions show a clearly blue theme
      in the bottom navigation selected state, buttons, focus borders, and
      network card icons.
- [ ] The home network summary renders one block per interface, with exactly
      one IPv4 row and one IPv6 row inside each block; different interfaces are
      never merged, and long rows scroll horizontally without overflow.
- [ ] Public IP, subnet, gateway, DNS, and MTU values are either real and
      source-labelled or explicitly unavailable; no fake/default network data
      appears.
- [ ] System locale selects one of the supported resource catalogs and no new
      feature UI depends on `isEnglish` or inline untranslated literals.
- [ ] The fourth destination is Me, its Settings action opens settings, density
      changes are reflected in All and Favorites, and persistence survives a
      reload.
- [ ] Me shows version, feedback email/copy, and website/browser-launch
      controls plus a real Copyright line with localized labels and platform
      failure handling.
- [ ] Host scanning rejects oversized ranges, stays within concurrency/time
      limits, and presents TCP reachability results without ICMP claims.
- [ ] Changes are committed in narrow conventional commits; pre-existing user
      changes and generated/unrelated HarmonyOS files are not included.

## Constraints and non-goals

- Do not invent network values when Dart or the current platform cannot expose
  them. Desktop and HarmonyOS adapters may have different capability sets.
- Do not add unrestricted port scanning, arbitrary CIDR expansion, privileged
  raw sockets, packet capture, exploit execution, credential attacks, or
  background monitoring.
- Keep network I/O in `lib/core/services/` and keep widgets focused on state and
  presentation.
