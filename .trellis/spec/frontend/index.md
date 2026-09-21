# Frontend Development Guidelines

Netrix is a single Flutter application. The frontend is organized around a
typed tool registry, pure/core services, and Material 3 pages/widgets.

## Guideline Index

| Guide | Description | Status |
|---|---|---|
| [Directory Structure](./directory-structure.md) | Actual Flutter module layout | Active |
| [Component Guidelines](./component-guidelines.md) | Material 3 and widget contracts | Active |
| [Hook Guidelines](./hook-guidelines.md) | Not applicable; no hook framework | N/A |
| [State Management](./state-management.md) | Local widget state and theme notifier | Active |
| [Quality Guidelines](./quality-guidelines.md) | Tool/service contracts and tests | Active |
| [Type Safety](./type-safety.md) | Typed models and boundary validation | Active |

## Pre-Development Checklist

Before changing a tool or page:

1. Read the registry, model, and service files that own the behavior.
2. Keep network I/O in `lib/core/services/`; keep widgets free of protocol
   parsing and socket exceptions.
3. Add or update a pure test for every validator/transformer and a widget test
   for user-visible navigation or state changes.
4. Preserve Material 3 theme tokens and responsive constraints.
5. Run `dart format lib test`, `flutter analyze`, and `flutter test`.

## Quality Check

- Verify every `ToolDefinition` has a unique id and a runner.
- Trace input validation from `ToolField` through the runner into the service.
- Verify failures become `ToolException`/`ToolResult.failure`, not uncaught UI
  exceptions.
- Verify network operations have bounded timeout, payload, and concurrency.
- Verify user-facing network labels describe TCP/DoH/external-service limits
  accurately.
