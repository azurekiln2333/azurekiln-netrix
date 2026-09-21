# Component Guidelines

## Material 3 Components

Use `Theme.of(context).colorScheme` and `textTheme` instead of hard-coded
surface/text colors. Use Material 3 controls such as `FilterChip`,
`FilledButton.icon`, `DropdownButtonFormField`, `Card`, and `IconButton` with
tooltips for icon-only actions.

## Tool Pages

`ToolPage` renders fields from `ToolDefinition.fields`. A field is represented
by a `ToolField` and writes normalized text into the values map passed to the
definition's `ToolRunner`:

```dart
typedef ToolRunner = Future<ToolResult> Function(Map<String, String> values);
```

The page owns loading/result state and disables duplicate runs. It must not
call `dart:io`, `http`, or WebSocket APIs directly.

## Result Presentation

Use `ToolResultView` for structured rows and bounded text panels. Long output
must be selectable and scrollable inside a constrained container. Copy actions
use `Clipboard` and an `IconButton` tooltip.

## Responsive Layout

Pages use `LayoutBuilder` and a constrained content width. Home cards use a
stable grid extent; the home grid supports `ToolCardDensity.standard` (176 px)
and `ToolCardDensity.compact` (124 px) through a Material 3
`SegmentedButton`. Tool forms use a max width and horizontal padding that
shrinks on narrow viewports. Text must not be allowed to resize grid tracks.

## Accessibility

- Every icon-only button has a tooltip.
- Form fields have visible labels and validation messages.
- Color is not the only success/failure signal; result status also has an icon
  and text.
- Result values use `SelectableText` so diagnostics can be copied without
  relying on visual selection precision.
