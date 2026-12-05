# State Management

## Local State

Use `StatefulWidget` for page-local state: search text/category on `HomePage`,
field controllers/loading/result on `ToolPage`. Dispose controllers in
`dispose()` and gate async updates with `mounted`.

## Shared State

`NetrixApp` owns the theme `ValueNotifier<ThemeMode>`. `HomePage` owns a
default `ToolStateStore` when the entry point does not inject one and passes
the same store to tool routes. Do not introduce a state-management package for
these small, typed notifiers.

## ToolStateStore Persistence Contract

### 1. Scope / Trigger

This contract applies when UI needs favorite ids or recent tool ids across
routes and launches. Tool inputs and network responses remain ephemeral.

### 2. Signatures

```dart
ToolStateStore({File? storageFile, Directory? storageDirectory});
ValueNotifier<Set<String>> favorites;
ValueNotifier<List<String>> recent;
ValueNotifier<bool> localNetworkExpanded;
Future<void> load();
Future<void> toggleFavorite(String toolId);
Future<void> recordRecent(String toolId);
Future<void> clearRecent();
void dispose();
```

### 3. Contracts

- The persisted JSON object has `favorites: string[]`, `recent: string[]`,
  `themeMode: string`, `cardDensity: string`, and
  `localNetworkExpanded: bool`.
- Favorite ids are normalized, unique, and sorted only for storage.
- Recent ids are unique, most-recent-first, and capped at 12.
- Mutations update the in-memory notifier synchronously, then serialize file
  writes through one FIFO future chain.
- Missing, malformed, or inaccessible files produce an empty/fallback state;
  persistence errors never escape into the widget tree.
- Missing `localNetworkExpanded` values use the expanded default for backwards
  compatibility with older state files.

### 4. Validation & Error Matrix

| Condition | Required behavior |
|---|---|
| Blank tool id | Ignore the mutation and complete normally |
| Duplicate recent id | Move it to the front |
| More than 12 recent ids | Drop entries after the twelfth |
| Missing or malformed JSON | Load empty state |
| File create/write failure | Keep notifier state usable and complete normally |
| Store disposed | Owner must not issue further mutations |

### 5. Good/Base/Bad Cases

- Good: recording `a`, then `b`, then `a` yields `['a', 'b']`.
- Base: a missing file starts with empty favorites and recent ids.
- Bad: a malformed JSON file must not crash app startup or navigation.

### 6. Tests Required

- Assert favorites and recent survive two stores using an injected temp file.
- Assert recent ordering, uniqueness, and the 12-item cap.
- Assert malformed and unavailable storage completes without throwing.
- Assert concurrent mutations preserve all ids and dispose releases notifiers.

### 7. Wrong vs Correct

#### Wrong

```dart
onPressed: () async => favorites.add(tool.id);
```

This bypasses persistence, allows duplicates, and exposes mutable state to the
widget tree.

#### Correct

```dart
onPressed: () => unawaited(store.toggleFavorite(tool.id));
```

The store owns normalization, synchronous UI state, serialized persistence,
and failure isolation.

## Server State

Network results are ephemeral. Do not cache them globally or persist input and
responses. A future cache must document retention, invalidation, and privacy
behavior before implementation.

## Common Mistakes

- Updating a disposed page after an awaited network call.
- Keeping a `TextEditingController` alive without disposing it.
- Duplicating the registry in page state instead of deriving the visible list
  from `kTools`.
- Mutating favorite/recent state directly in widgets instead of using
  `ToolStateStore`.
