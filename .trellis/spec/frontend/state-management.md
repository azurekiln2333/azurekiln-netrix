# State Management

## Local State

Use `StatefulWidget` for page-local state: search text/category on `HomePage`,
field controllers/loading/result on `ToolPage`. Dispose controllers in
`dispose()` and gate async updates with `mounted`.

## Shared State

Theme mode is the only app-wide state currently. `NetrixApp` owns a
`ValueNotifier<ThemeMode>` and passes it to `HomePage`; do not introduce a
state-management package for a single notifier.

## Server State

Network results are ephemeral. Do not cache them globally or persist input and
responses. A future cache must document retention, invalidation, and privacy
behavior before implementation.

## Common Mistakes

- Updating a disposed page after an awaited network call.
- Keeping a `TextEditingController` alive without disposing it.
- Duplicating the registry in page state instead of deriving the visible list
  from `kTools`.
