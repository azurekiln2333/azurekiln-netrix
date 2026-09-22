# Technical Design

## Boundaries

The registry remains the only tool source of truth. `ToolDefinition` continues
to describe the user-facing contract, while pure parsing/formatting belongs in
core services and network operations remain in `NetworkService`. UI pages only
filter, navigate, collect field values, and present `ToolResult`.

## Shared State

Add a small `ToolStateStore` service under `lib/core/services/` with:

- a `ValueNotifier<Set<String>>` for favorite ids;
- a bounded `ValueNotifier<List<String>>` for recent ids;
- asynchronous `load`, `toggleFavorite`, `recordRecent`, and `clearRecent`;
- a JSON file adapter using `dart:io` with a safe fallback when the runtime
  storage directory cannot be written. The adapter must never block startup or
  throw into the widget tree.

The app owns one store and passes it to the home shell and tool pages. No state
management package or duplicate registry is introduced. The store accepts ids
only; UI derives `ToolDefinition` objects from `kTools`.

## Home Shell

Refactor `HomePage` into a shell with an enum-backed selected destination. The
body destinations are:

1. Home: search, category filters, density control, and all filtered tools.
2. Favorites: the same row renderer restricted to favorite ids.
3. Recent: the same row renderer ordered by the store's recent ids.
4. Settings: density, theme, and clear-recent action.

The `NavigationBar` is the only bottom navigation. `ToolPage` receives the
store, exposes a favorite icon in its app bar, and records the tool after the
first successful route entry.

Compact cards use a `SliverList` with a fixed `SliverToBoxAdapter` row height
of 68 px plus list spacing. The standard mode keeps a readable grid for users
who prefer descriptions. The row itself owns the tap target, favorite tooltip,
and forward arrow so all controls stay horizontally aligned.

## Tool Expansion

Add offline-safe helpers for common network-engineering workflows: IPv4 range
membership, reverse DNS name formatting, query-string parsing, HTTP status and
content-type inspection, basic auth/URL encoding, timestamp conversion, and
network mask/port reference helpers. Network tools use existing bounded
`NetworkService` operations where applicable. Each registry entry is added in
one coherent registry/service commit and covered by pure tests.

## Compatibility And Failure Handling

No native OHOS plugin is required for this feature. `dart:io` is already part
of the app's existing network surface. Storage errors are treated as a best
effort persistence failure and leave the in-memory store usable. Tool input
errors remain `ToolException`s and tool execution remains guarded by
`ToolPage`.
