# Directory Structure

## Layout

```text
lib/
├── main.dart
├── core/
│   ├── models.dart
│   ├── registry.dart
│   ├── theme.dart
│   └── services/
│       ├── address_service.dart
│       ├── network_service.dart
│       └── text_service.dart
├── ui/
│   ├── home_page.dart
│   └── tool_page.dart
└── widgets/
    └── common.dart
test/
├── core_services_test.dart
├── registry_test.dart
└── widget_test.dart
```

## Module Boundaries

- `core/models.dart` owns shared input, result, category, and tool contracts.
- `core/registry.dart` is the single source of truth for the tool list.
- `core/services/` owns pure transformations and all network operations.
- `ui/` owns page-level state and navigation.
- `widgets/` owns reusable Material 3 result and input presentation.
- `test/` mirrors the core/UI boundaries; pure services must be testable offline.

## Naming

- Files use `snake_case.dart`.
- Public model/service names use PascalCase; fields and functions use camelCase.
- Tool ids are stable lowercase kebab-case strings and must not be renamed for
  display copy changes.
