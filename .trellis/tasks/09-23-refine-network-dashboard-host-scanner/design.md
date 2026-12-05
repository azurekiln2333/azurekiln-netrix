# Technical Design

## Boundaries

The Flutter UI remains in `lib/ui/` and consumes typed values. Network
discovery and host scanning stay in `lib/core/services/`. Locale resources are
owned by `lib/core/localization.dart` or the project's generated localization
boundary, and persistence continues through `ToolStateStore`.

## Network snapshot

Introduce a typed snapshot rather than passing a loose map to the home page.
The snapshot should separate:

- local interfaces and typed IPv4/IPv6 address lists;
- public IP result plus external-source metadata;
- per-interface subnet/prefix when a platform adapter can provide a netmask;
- gateway, DNS servers, and MTU as optional values with capability/source
  metadata and an error/unavailable reason.

The base Dart implementation can reliably provide interface addresses and the
existing ipify public-IP call. Platform adapters may add route, resolver, and
link metadata. If no safe adapter exists for a target, the snapshot returns an
explicit unavailable value. The UI must not infer a gateway, DNS server, MTU,
or prefix from an unrelated default.

The home view renders one compact block per interface. Each block contains the
interface name followed by exactly two horizontally scrollable rows: all IPv4
addresses belonging to that interface and all IPv6 addresses belonging to that
interface. Metadata is rendered as compact labeled rows below or beside the
interface blocks, with stable constraints for narrow screens. No address from
one interface may be displayed in another interface's block.

## Host scanner

Add a typed request/result contract in the network service layer:

- parse one private IPv4 CIDR and reject non-private or oversized ranges;
- parse a bounded set of TCP ports;
- generate at most 256 host targets;
- probe with a bounded worker pool and per-connection timeout;
- return host/port/latency/status rows, preserving unknown/error states.

The registry exposes this through a normal `ToolDefinition`, so the existing
tool page supplies validation, loading, failure, and structured result views.
The service must not use ICMP claims or unbounded `Future.wait` fan-out.

## Localization

Use a locale-keyed resource catalog and `LocalizationsDelegate`. The lookup
selects the most specific supported locale first, then language, then the
default Simplified Chinese/English fallback. Widgets receive a localized
value object and do not branch on a boolean language flag. New strings for the
network summary, Me/settings, scanner, and action tooltips belong in the
catalog before use.

## Me/settings navigation

Keep one `_HomeDestination.mine` destination and a page-local settings state.
The Me page owns the Settings action, About/version/Copyright card, feedback
card, and website action. Settings keeps the existing persisted theme, density, and
recent-history operations. All/Favorites/Home derive their layout from the
same `ToolCardDensity` notifier.

Website opening should use a platform-supported external URL adapter. The
button must handle a failed launch and leave a copyable URL fallback rather
than silently doing nothing.

## Verification

Add pure service tests for host limits/address grouping and widget tests for
the two scrollable address rows, blue navigation state, Me/settings routing,
favorite density behavior, locale lookup, and feedback/website actions. Run
the full Flutter test/analyze commands after the final integration pass.
