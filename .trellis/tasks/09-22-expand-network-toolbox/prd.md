# Expand network toolbox UX and tool coverage

## Goal

Make Netrix a dense, usable network toolbox while keeping `netrix_ohos` as the
real HarmonyOS Flutter module name and preserving the Hvigor compatibility link
required by the current Flutter OHOS plugin.

## Requirements

- Compact mode is a true horizontal row: icon, title/English label, category or
  short description, favorite action, and enter arrow share one low-height row.
- Compact rows use stable dimensions and remain readable on narrow phones; the
  compact row target is 64-72 px high, with no stacked icon/title/arrow layout.
- Add bottom navigation for Home, Favorites, Recent, and Settings. Navigation
  must work without duplicating the registry or losing the current search and
  category filters.
- Favorites are toggleable from both the row and tool page, persist locally,
  and render an explicit empty state. Recent tools are bounded and persisted in
  most-recent-first order.
- Expand the registry from 31 tools to at least 50 tools. Every new entry must
  have a stable id, typed fields, a real runner, bounded validation, and either
  a pure service implementation or an existing network service call.
- Keep network calls in `lib/core/services/`, preserve explicit timeouts and
  response limits, and keep `ToolResult` as the UI contract.
- Keep the app compatible with the existing Flutter OHOS toolchain. Do not add
  a dependency that requires an unavailable OHOS native plugin without a
  fallback.
- Debug and verification commands must be serial; stop only processes started
  for this repository and do not leave Dart/Flutter worker processes running.

## Acceptance Criteria

- [ ] Compact mode renders icon, text, favorite control, and arrow in one row,
      with a measured height below the current 124 px card.
- [ ] Bottom navigation switches Home, Favorites, Recent, and Settings views;
      the app starts on Home and tool navigation works from every tool list.
- [ ] Favorite changes survive an app restart through the storage abstraction;
      invalid or unavailable storage degrades to an empty in-memory state.
- [ ] Recent tools are recorded after opening a tool, capped at 12 entries, and
      can be cleared from Settings.
- [ ] Registry tests assert at least 50 unique tools and every tool has a
      runner; pure service tests cover new validators/transformers.
- [ ] `dart format lib test`, `flutter analyze`, `flutter test`, and the
      DevEco Hvigor sync command pass, or any pre-existing lint/build limitation
      is documented with its exact output.
- [ ] Each coherent implementation step has its own conventional Git commit;
      user-owned dirty files remain unstaged.

## Out Of Scope

- User accounts, cloud synchronization, background monitoring, packet capture,
  privileged raw sockets, and ICMP implementation.
- Renaming the actual OHOS module away from `netrix_ohos`.
