# Technical Design: Complete Material 3 Network Toolbox

## Architecture

The application remains a single Flutter package with four practical layers:

```text
lib/ui + lib/widgets
        |
lib/core/tool_definitions.dart (registry and input contracts)
        |
lib/core/services/*.dart (network and pure operations)
        |
dart:io / http / dio / web_socket_channel / crypto
```

The UI owns presentation state only. Each tool definition exposes a stable id,
category, icon, description, input schema, and an async runner returning a
typed `ToolResult`. The registry is the single source of truth for home-screen
search, category counts, routing, and test coverage.

## Contracts

### Tool definition

- `id`: stable kebab-case identifier.
- `category`: one of the user-visible categories.
- `inputs`: ordered fields with required/optional validation and input kind.
- `run(values)`: receives normalized strings and returns `ToolResult`.
- A runner must throw only typed/user-displayable errors at the UI boundary;
  lower-level exceptions are normalized in the service layer.

### Tool result

- `title` and optional `summary` for the result header.
- ordered key/value rows for scan-friendly data.
- optional text panels for JSON/body/raw output.
- `ok`, `elapsed`, and `error` for consistent success/failure rendering.
- Body and batch outputs are bounded before they reach the widget tree.

## Service boundaries

- `NetworkService`: host resolution, TCP connect, bounded batch scan, local
  interfaces, HTTP request, DoH request, public IP, and WebSocket probe.
- `AddressService`: IPv4 parsing and CIDR calculations without network access.
- `TextService`: Base64, URL, hex, digest, JSON, and JWT operations without
  network access.
- `ToolException`: shared domain error used for validation and normalized
  runtime failures.

These boundaries allow pure tests to run offline and permit network services to
be replaced by fakes in future widget tests.

## UI flow

1. `NetrixApp` owns theme mode and app-wide theme.
2. `HomePage` filters the registry by query/category and opens a definition.
3. `ToolPage` renders fields from the definition, validates on run, disables
   duplicate submissions, and presents a shared `ToolResultView`.
4. Long text uses selectable monospace panels with copy actions; no result is
   rendered as an unbounded layout child.

## Platform and safety decisions

- “Ping” is labelled as a host reachability/latency probe and uses TCP, not a
  misleading raw ICMP claim.
- Batch scans cap ports at 256 per run and use a small fixed concurrency.
- HTTP and DoH calls have explicit timeouts and response-size limits.
- Public IP lookup uses a single documented HTTPS endpoint.
- WebSocket testing closes the channel after a bounded observation window.
- Input is validated at the tool form boundary; services still enforce their
  own protocol limits so alternate callers cannot bypass them.

## Compatibility and migration

- Replace incomplete current `models.dart`, `net_probe.dart`, `registry.dart`,
  `theme.dart`, and `widgets/common.dart` with one coherent contract rather
  than preserving the two competing tool models.
- Add missing `lib/ui/` files and direct dependencies required by the final
  service implementation.
- Preserve existing app identifier and platform directories; do not alter
  generated platform output unless a build check proves it necessary.
- Keep unrelated pre-existing worktree changes out of product commits.

## Rollback

Each implementation batch is independently committed:

1. planning artifacts
2. core contracts and pure utilities
3. network services and registry
4. Material 3 shell and tool pages
5. tests and documentation

If a batch fails verification, only that batch is corrected or reverted; later
batches are not mixed into the same commit.
