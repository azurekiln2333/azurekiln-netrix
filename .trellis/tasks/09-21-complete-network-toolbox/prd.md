# Complete Material 3 network toolbox

## Goal

Deliver a usable Flutter Material 3 network toolbox for desktop, mobile, web
where the platform permits it, and HarmonyOS builds already supported by the
repository. A user should be able to choose a tool from a searchable home
screen, enter validated input, run the operation, and inspect a structured
result or a clear failure without leaving the app.

## Background and confirmed facts

- The repository is a single Flutter application with no configured packages.
- `lib/main.dart` references missing UI and theme symbols.
- Several existing files contain incomplete/truncated Dart code, so the app
  does not currently pass `flutter analyze`.
- The default counter test does not cover the product.
- Material 3 is the requested visual standard.
- The current dependency set already includes `http`, `dio`, and
  `web_socket_channel`; cryptographic operations may use the direct `crypto`
  dependency when added explicitly.

## Requirements

### R1. Product shell

- Provide a Material 3 application shell with light, dark, and system theme
  modes.
- Provide a searchable, category-filterable tool home screen.
- Keep navigation predictable: home -> tool -> home, with clear loading,
  success, empty, and error states.
- Use responsive layouts that remain usable on narrow mobile screens and wide
  desktop windows.

### R2. Diagnostics tools

- Host reachability / latency probe using a TCP connection with a selectable
  port, because portable Flutter code cannot promise raw ICMP everywhere.
- TCP port check for one port.
- Bounded batch TCP port scanner accepting single ports, comma-separated ports,
  and ranges; expose timeout and concurrency limits in the implementation.
- URL/host parser and connectivity summary.

### R3. DNS and address tools

- Hostname lookup showing deduplicated IPv4/IPv6 addresses.
- DNS-over-HTTPS record lookup for A, AAAA, CNAME, MX, NS, TXT, and PTR where
  the selected resolver supports the record type.
- IPv4 validation, integer conversion, and CIDR subnet calculator showing
  network, broadcast, usable range, host count, and mask.
- Public IP lookup through a documented external endpoint with failure state.
- Local interface listing showing interface names and addresses.

### R4. Web and API tools

- HTTP request tester supporting GET, POST, PUT, PATCH, DELETE, HEAD, URL,
  headers, and body; show status, timing, response headers, and a bounded body
  preview.
- JSON formatter/validator.
- WebSocket connection tester with URL, optional message, and received output.
- URL parser showing scheme, host, port, path, query, and fragment.

### R5. Text and security-adjacent utilities

- Base64 encode/decode, URL encode/decode, hexadecimal encode/decode, and
  common digest hashing.
- JWT payload viewer that decodes locally without claiming signature validity;
  display a warning when no verification key is supplied.
- No exploit execution, credential harvesting, password brute force, stealth,
  persistence, or unbounded scanning.

### R6. Quality and documentation

- Replace the template counter test with focused tests for validators,
  subnet calculations, encoding, JWT parsing, and tool registration.
- Keep network calls behind testable service boundaries and map failures to
  user-readable `ToolException` messages.
- Update README in Simplified Chinese, Traditional Chinese, and English with
  tool coverage, platform limitations, privacy notes, and run/test commands.
- Keep Material 3 conventions and the project source comments/docs in English
  where the local spec requires it; user-facing UI may be Simplified Chinese.

## Acceptance Criteria

- [ ] `flutter analyze` completes with no errors.
- [ ] `flutter test` passes and covers pure utility behavior plus the main
      shell/tool registration.
- [ ] The app launches to a non-empty Material 3 home screen with all tool
      categories and search/filter behavior.
- [ ] Every listed tool has an entry point, input validation, loading state,
      successful result view, and failure view.
- [ ] Network operations have bounded timeouts or bounded input sizes and do
      not crash when offline, malformed input is entered, or a remote endpoint
      returns an error.
- [ ] No unbounded port range or unrestricted concurrent request can be started
      from the UI.
- [ ] README documents that TCP probing is not ICMP ping and identifies
      external services used by public IP and DNS-over-HTTPS tools.
- [ ] Product changes are committed in logical standard-convention Git commits;
      unrelated pre-existing dirty files are not staged.

## Out of scope

- Raw ICMP implementation requiring elevated privileges or platform-specific
  native plugins.
- Full WHOIS/RDAP database synchronization, packet capture, VPN control,
  firewall configuration, or OS route-table mutation.
- Vulnerability scanning, credential attacks, exploit payloads, or covert
  reconnaissance features.
- Backend accounts, persistence, analytics, or cloud synchronization.

## Risks and deferred items

- Web and HarmonyOS networking support can differ from desktop/mobile socket
  behavior; platform-specific failures must be surfaced rather than hidden.
- Public IP and DNS-over-HTTPS results depend on third-party availability and
  should be treated as diagnostic conveniences, not authoritative security
  evidence.
- A later task may add native ICMP adapters if platform permissions and a
  maintained plugin are selected.

## Open questions

None blocking after the user's confirmation to proceed with the recommended
safe tool scope and Material 3 implementation.
