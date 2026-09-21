# Type Safety

## Shared Types

Put cross-layer contracts in `lib/core/models.dart`: `ToolDefinition`,
`ToolField`, `ToolResult`, `ResultRow`, `ToolPanel`, and `ToolException`.
Services should return typed value objects such as `SubnetInfo`, `TcpProbe`,
and `HttpResultData` instead of maps consumed directly by widgets.

## Boundary Validation

Validate user strings at the tool/service boundary with helpers such as
`requireValue`, `requireHost`, `requirePort`, and `parsePortList`. Use typed
`ToolException` for expected invalid input and normalize platform/network
exceptions before they reach UI code.

## JSON and Dynamic Data

External JSON is decoded into `Object?` and checked before fields are read. JWT
decoding is intentionally display-only and must not be described as signature
verification. Avoid `dynamic` in public service signatures; local dynamic use
must be narrowed immediately.

## Forbidden Patterns

- Do not use untyped maps as the result contract between service and widget.
- Do not use `catch` to silently discard a failed network operation.
- Do not cast external JSON fields without checking their runtime type.
