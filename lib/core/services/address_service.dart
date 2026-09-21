import '../models.dart';

class IPv4Address {
  const IPv4Address(this.value);

  final int value;

  factory IPv4Address.parse(String raw) {
    final List<String> parts = raw.trim().split('.');
    if (parts.length != 4) throw ToolException('IPv4 地址必须包含四段');
    int value = 0;
    for (final String part in parts) {
      if (part.isEmpty || !RegExp(r'^\d{1,3}$').hasMatch(part)) {
        throw ToolException('无效的 IPv4 地址：$raw');
      }
      final int octet = int.parse(part);
      if (octet > 255) throw ToolException('IPv4 段超出 0-255：$raw');
      value = (value << 8) | octet;
    }
    return IPv4Address(value);
  }

  String get dotted {
    return '${(value >> 24) & 255}.${(value >> 16) & 255}.'
        '${(value >> 8) & 255}.${value & 255}';
  }

  @override
  String toString() => dotted;
}

class SubnetInfo {
  const SubnetInfo({
    required this.input,
    required this.prefix,
    required this.network,
    required this.broadcast,
    required this.firstHost,
    required this.lastHost,
    required this.hostCount,
    required this.mask,
  });

  final String input;
  final int prefix;
  final String network;
  final String broadcast;
  final String firstHost;
  final String lastHost;
  final int hostCount;
  final String mask;
}

SubnetInfo calculateSubnet(String raw) {
  final String input = requireValue(raw, field: 'CIDR');
  final List<String> parts = input.split('/');
  if (parts.length != 2) throw ToolException('CIDR 格式应为 192.168.1.0/24');
  final IPv4Address address = IPv4Address.parse(parts[0]);
  final int? prefix = int.tryParse(parts[1]);
  if (prefix == null || prefix < 0 || prefix > 32) {
    throw ToolException('IPv4 前缀必须是 0-32');
  }
  final int mask = prefix == 0 ? 0 : (0xffffffff << (32 - prefix)) & 0xffffffff;
  final int network = address.value & mask;
  final int broadcast = network | (~mask & 0xffffffff);
  final int total = 1 << (32 - prefix);
  final int hostCount = prefix >= 31 ? total : total - 2;
  final int first = prefix >= 31 ? network : network + 1;
  final int last = prefix >= 31 ? broadcast : broadcast - 1;

  return SubnetInfo(
    input: input,
    prefix: prefix,
    network: IPv4Address(network).dotted,
    broadcast: IPv4Address(broadcast).dotted,
    firstHost: IPv4Address(first).dotted,
    lastHost: IPv4Address(last).dotted,
    hostCount: hostCount,
    mask: IPv4Address(mask).dotted,
  );
}
