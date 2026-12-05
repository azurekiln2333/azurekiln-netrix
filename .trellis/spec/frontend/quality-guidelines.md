# Quality Guidelines

## Scope / Trigger

- Trigger: the toolbox crosses Flutter UI, typed tool contracts, pure
  transformations, and external network services.
- Scope: all definitions under `lib/core/`, `lib/ui/`, `lib/widgets/`, and
  their tests.

## Signatures

- `ToolRunner = Future<ToolResult> Function(Map<String, String> values)`
- `NetworkService` owns `resolveHost`, `tcpProbe`, `checkPort`, `scanPorts`,
  `dnsOverHttps`, `dnsPropagation`, `rdapLookup`, `inspectTls`, `publicIp`,
  `localInterfaces`, `httpRequest`, and `webSocketProbe`.
- Pure services expose functions such as `calculateSubnet`, `formatJson`,
  `decodeJwt`, and codec/digest functions that throw `ToolException` on bad
  input.

## Contracts

- Every tool has a unique stable id, category, fields, and runner in
  `kTools`.
- The current registry contains 51 tools; update the registry test whenever a
  tool is intentionally added or removed.
- Runner input is a string map keyed by `ToolField.id`; required fields are
  rejected before the runner is called.
- Results contain a title, optional summary, rows, bounded panels, and `ok`.
- Network limits are part of the contract: port scans max at 256 ports with
  batches of 12, HTTP body/request body limits are 256 KB/1 MB, and network
  calls have explicit timeouts.
- Locale-sensitive UI text must come from the keyed resource catalog; do not
  branch on a boolean language flag or add new inline translated literals.
- Private host scans are diagnostic TCP probes only: accept private IPv4 CIDR
  input, cap hosts at 256, cap ports at 16, and keep concurrency bounded.
- Address planners cap generated CIDR output at 256 entries. RDAP responses
  are capped at 512 KB. TLS inspection accepts an invalid certificate only to
  read its metadata and must state that it did not establish trust.
- TCP reachability is labelled as TCP, DNS records use Cloudflare DoH, and
  public IP uses ipify; these are diagnostic conveniences, not authority.

## Validation and Error Matrix

| Condition | Required behavior |
|---|---|
| Empty required field | Form validation prevents the run |
| Invalid host/URL/port/CIDR | Throw `ToolException` with a user-readable message |
| DNS/HTTP/socket timeout | Convert to `ToolException`, keep the app alive |
| Oversized request/body/port list | Reject before unbounded work |
| Remote non-2xx or malformed payload | Show failure or bounded result, never crash |
| JWT input | Decode locally and explicitly state that signature validity is not verified |

## Good, Base, and Bad Cases

- Good: `calculateSubnet('192.168.1.42/24')` returns network, broadcast, host
  range, mask, and 254 hosts.
- Base: an empty optional HTTP headers/body field produces a valid request.
- Bad: `parsePortList('1-257')` throws instead of starting an unbounded scan.

## Tests Required

- Pure tests assert port parsing, IPv4/CIDR edge cases, codecs, digest, JSON,
  and JWT header/payload fields.
- Registry tests assert 31 unique ids and request-header parsing behavior.
- Widget tests assert Material 3 home rendering, search filtering, scrolling to
  a filtered card, and navigation into a tool page.
- Widget tests assert bottom navigation, compact row height, favorite toggles,
  and recent-history navigation.
- Run `flutter analyze` and `flutter test` before each implementation commit.

## Wrong vs Correct

### Wrong

```dart
onPressed: () => Socket.connect(host, port);
```

This leaks socket errors into the widget and has no timeout or result contract.

### Correct

```dart
final ToolResult result = await tool.run(values);
```

The runner delegates to `NetworkService`, applies limits, maps failures to
`ToolException`, and returns a `ToolResult` for `ToolResultView`.

## Anti-Patterns

- Do not add a second tool registry or duplicate category enum.
- Do not label TCP connection tests as ICMP Ping.
- Do not put raw network calls in widgets.
- Do not add unbounded port ranges, response bodies, concurrency, or retries.
