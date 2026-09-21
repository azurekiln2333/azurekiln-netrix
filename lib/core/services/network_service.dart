import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models.dart';

class TcpProbe {
  const TcpProbe(
      {required this.host,
      required this.port,
      required this.elapsed,
      this.address});

  final String host;
  final int port;
  final Duration elapsed;
  final String? address;
}

class PortProbe {
  const PortProbe(
      {required this.port, required this.open, required this.elapsed});

  final int port;
  final bool open;
  final Duration elapsed;
}

class DnsRecordResult {
  const DnsRecordResult(
      {required this.name, required this.type, required this.records});

  final String name;
  final String type;
  final List<String> records;
}

class HttpResultData {
  const HttpResultData({
    required this.method,
    required this.url,
    required this.statusCode,
    required this.reasonPhrase,
    required this.elapsed,
    required this.headers,
    required this.body,
    required this.truncated,
  });

  final String method;
  final String url;
  final int statusCode;
  final String? reasonPhrase;
  final Duration elapsed;
  final Map<String, String> headers;
  final String body;
  final bool truncated;
}

class LocalInterfaceInfo {
  const LocalInterfaceInfo({required this.name, required this.addresses});

  final String name;
  final List<String> addresses;
}

class DnsResolverResult {
  const DnsResolverResult({
    required this.resolver,
    required this.records,
    this.error,
  });

  final String resolver;
  final List<String> records;
  final String? error;
}

class RdapResult {
  const RdapResult({
    required this.target,
    required this.kind,
    required this.name,
    required this.handle,
    required this.status,
    required this.events,
    required this.body,
  });

  final String target;
  final String kind;
  final String? name;
  final String? handle;
  final List<String> status;
  final List<String> events;
  final String body;
}

class TlsInfo {
  const TlsInfo({
    required this.host,
    required this.port,
    required this.subject,
    required this.issuer,
    required this.validFrom,
    required this.validTo,
    required this.derLength,
  });

  final String host;
  final int port;
  final String subject;
  final String issuer;
  final DateTime? validFrom;
  final DateTime? validTo;
  final int derLength;
}

/// Network operations with bounded timeouts and user-facing failures.
class NetworkService {
  const NetworkService();

  Future<List<InternetAddress>> resolveHost(String rawHost) async {
    final String host = hostFromInput(rawHost);
    try {
      final List<InternetAddress> addresses = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 8));
      final Map<String, InternetAddress> unique = <String, InternetAddress>{
        for (final InternetAddress address in addresses)
          address.address: address,
      };
      if (unique.isEmpty) throw ToolException('无法解析 $host');
      return unique.values.toList()
        ..sort((InternetAddress a, InternetAddress b) =>
            a.address.compareTo(b.address));
    } on ToolException {
      rethrow;
    } on TimeoutException {
      throw ToolException('解析 $host 超时');
    } on SocketException catch (error) {
      throw ToolException('解析 $host 失败：${error.message}');
    }
  }

  Future<TcpProbe> tcpProbe(
      {required String rawHost, required int port}) async {
    final String host = hostFromInput(rawHost);
    final Stopwatch stopwatch = Stopwatch()..start();
    Socket? socket;
    try {
      socket =
          await Socket.connect(host, port, timeout: const Duration(seconds: 5));
      return TcpProbe(
        host: host,
        port: port,
        elapsed: stopwatch.elapsed,
        address: socket.remoteAddress.address,
      );
    } on TimeoutException {
      throw ToolException('连接 $host:$port 超时');
    } on SocketException catch (error) {
      throw ToolException('无法连接 $host:$port：${error.message}');
    } finally {
      stopwatch.stop();
      socket?.destroy();
    }
  }

  Future<PortProbe> checkPort(
      {required String rawHost, required int port}) async {
    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      await tcpProbe(rawHost: rawHost, port: port);
      return PortProbe(port: port, open: true, elapsed: stopwatch.elapsed);
    } on ToolException {
      return PortProbe(port: port, open: false, elapsed: stopwatch.elapsed);
    } finally {
      stopwatch.stop();
    }
  }

  Future<List<PortProbe>> scanPorts(
      {required String rawHost, required List<int> ports}) async {
    if (ports.isEmpty || ports.length > 256) {
      throw ToolException('端口数量必须在 1-256 之间');
    }
    final List<PortProbe> results = <PortProbe>[];
    for (int offset = 0; offset < ports.length; offset += 12) {
      final int end = (offset + 12).clamp(0, ports.length);
      final List<PortProbe> batch = await Future.wait(
        ports
            .sublist(offset, end)
            .map((int port) => checkPort(rawHost: rawHost, port: port)),
      );
      results.addAll(batch);
    }
    return results
      ..sort((PortProbe a, PortProbe b) => a.port.compareTo(b.port));
  }

  Future<DnsRecordResult> dnsOverHttps(
      {required String rawName, required String type}) async {
    final String name = requireHost(rawName, field: '域名');
    final String recordType = type.toUpperCase();
    const Set<String> supported = <String>{
      'A',
      'AAAA',
      'CNAME',
      'MX',
      'NS',
      'TXT',
      'PTR'
    };
    if (!supported.contains(recordType))
      throw ToolException('不支持的 DNS 记录类型：$type');
    final Uri uri =
        Uri.https('cloudflare-dns.com', '/dns-query', <String, String>{
      'name': name,
      'type': recordType,
    });
    final http.Client client = http.Client();
    try {
      final http.Response response =
          await client.get(uri, headers: <String, String>{
        'accept': 'application/dns-json',
      }).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw ToolException('DNS 服务返回 HTTP ${response.statusCode}');
      }
      if (response.body.length > 256 * 1024) throw ToolException('DNS 响应过大');
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw ToolException('DNS 响应格式无效');
      final List<String> records = <String>[];
      final Object? answer = decoded['Answer'];
      if (answer is List<Object?>) {
        for (final Object? item in answer) {
          if (item is Map<String, dynamic> && item['data'] is String) {
            records.add(item['data'] as String);
          }
        }
      }
      return DnsRecordResult(name: name, type: recordType, records: records);
    } on TimeoutException {
      throw ToolException('DNS 查询超时');
    } on FormatException {
      throw ToolException('DNS 响应不是有效 JSON');
    } on SocketException catch (error) {
      throw ToolException('DNS 查询失败：${error.message}');
    } finally {
      client.close();
    }
  }

  Future<String> publicIp() async {
    final http.Client client = http.Client();
    try {
      final http.Response response = await client
          .get(Uri.https(
              'api.ipify.org', '/', <String, String>{'format': 'json'}))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200)
        throw ToolException('公网 IP 服务返回 HTTP ${response.statusCode}');
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['ip'] is! String) {
        throw ToolException('公网 IP 响应格式无效');
      }
      return decoded['ip'] as String;
    } on TimeoutException {
      throw ToolException('公网 IP 查询超时');
    } on FormatException {
      throw ToolException('公网 IP 响应不是有效 JSON');
    } on SocketException catch (error) {
      throw ToolException('公网 IP 查询失败：${error.message}');
    } finally {
      client.close();
    }
  }

  Future<List<DnsResolverResult>> dnsPropagation({
    required String rawName,
    required String type,
  }) async {
    final String name = requireHost(rawName, field: '域名');
    final String recordType = type.toUpperCase();
    const Map<String, String> resolvers = <String, String>{
      'Cloudflare': 'cloudflare-dns.com',
      'Google': 'dns.google',
      'AdGuard': 'dns.adguard-dns.com',
    };
    final http.Client client = http.Client();
    try {
      return await Future.wait(
        resolvers.entries.map(
          (MapEntry<String, String> entry) => _queryResolver(
            client,
            label: entry.key,
            host: entry.value,
            name: name,
            type: recordType,
          ),
        ),
      );
    } finally {
      client.close();
    }
  }

  Future<DnsResolverResult> _queryResolver(
    http.Client client, {
    required String label,
    required String host,
    required String name,
    required String type,
  }) async {
    try {
      final Uri uri = Uri.https(host, '/dns-query', <String, String>{
        'name': name,
        'type': type,
      });
      final http.Response response = await client.get(uri, headers: <String, String>{
        'accept': 'application/dns-json',
      }).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        return DnsResolverResult(
          resolver: label,
          records: const <String>[],
          error: 'HTTP ${response.statusCode}',
        );
      }
      if (response.body.length > 256 * 1024) {
        return DnsResolverResult(resolver: label, records: const <String>[], error: '响应过大');
      }
      final Object? decoded = jsonDecode(response.body);
      final List<String> records = <String>[];
      if (decoded is Map<String, dynamic> && decoded['Answer'] is List<Object?>) {
        for (final Object? item in decoded['Answer'] as List<Object?>) {
          if (item is Map<String, dynamic> && item['data'] is String) {
            records.add(item['data'] as String);
          }
        }
      }
      return DnsResolverResult(resolver: label, records: records);
    } on TimeoutException {
      return DnsResolverResult(resolver: label, records: const <String>[], error: '查询超时');
    } on Object catch (error) {
      return DnsResolverResult(resolver: label, records: const <String>[], error: error.toString());
    }
  }

  Future<RdapResult> rdapLookup(String rawTarget) async {
    final String target = requireValue(rawTarget, field: 'IP 或域名');
    final InternetAddress? ip = InternetAddress.tryParse(target);
    final String kind = ip == null ? 'domain' : 'ip';
    final Uri uri = Uri.https('rdap.org', '/$kind/${Uri.encodeComponent(target)}');
    final http.Client client = http.Client();
    try {
      final http.Response response = await client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ToolException('RDAP 服务返回 HTTP ${response.statusCode}');
      }
      if (response.body.length > 512 * 1024) throw ToolException('RDAP 响应过大');
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw ToolException('RDAP 响应格式无效');
      final List<String> status = decoded['status'] is List<Object?>
          ? (decoded['status'] as List<Object?>).whereType<String>().toList()
          : <String>[];
      final List<String> events = <String>[];
      if (decoded['events'] is List<Object?>) {
        for (final Object? item in decoded['events'] as List<Object?>) {
          if (item is Map<String, dynamic>) {
            events.add('${item['eventAction'] ?? 'event'}: ${item['eventDate'] ?? '-'}');
          }
        }
      }
      return RdapResult(
        target: target,
        kind: kind,
        name: decoded['name'] as String?,
        handle: decoded['handle'] as String?,
        status: status,
        events: events,
        body: const JsonEncoder.withIndent('  ').convert(decoded),
      );
    } on TimeoutException {
      throw ToolException('RDAP 查询超时');
    } on FormatException {
      throw ToolException('RDAP 响应不是有效 JSON');
    } on SocketException catch (error) {
      throw ToolException('RDAP 查询失败：${error.message}');
    } finally {
      client.close();
    }
  }

  Future<TlsInfo> inspectTls({required String rawHost, required int port}) async {
    final String host = hostFromInput(rawHost);
    SecureSocket? socket;
    try {
      socket = await SecureSocket.connect(
        host,
        port,
        timeout: const Duration(seconds: 8),
        onBadCertificate: (_) => true,
      );
      final X509Certificate? certificate = socket.peerCertificate;
      if (certificate == null) throw ToolException('服务器没有返回 TLS 证书');
      return TlsInfo(
        host: host,
        port: port,
        subject: certificate.subject,
        issuer: certificate.issuer,
        validFrom: certificate.startValidity,
        validTo: certificate.endValidity,
        derLength: certificate.der.length,
      );
    } on TimeoutException {
      throw ToolException('TLS 连接超时');
    } on SocketException catch (error) {
      throw ToolException('TLS 连接失败：${error.message}');
    } finally {
      await socket?.close();
    }
  }

  Future<List<LocalInterfaceInfo>> localInterfaces() async {
    try {
      final List<NetworkInterface> interfaces = await NetworkInterface.list(
        includeLoopback: true,
        includeLinkLocal: true,
      );
      return interfaces
          .map((NetworkInterface item) => LocalInterfaceInfo(
                name: item.name,
                addresses: item.addresses
                    .map((InternetAddress address) => address.address)
                    .toList(),
              ))
          .toList();
    } on SocketException catch (error) {
      throw ToolException('读取本机网卡失败：${error.message}');
    }
  }

  Future<HttpResultData> httpRequest({
    required String method,
    required String rawUrl,
    String rawHeaders = '',
    String body = '',
  }) async {
    final Uri? uri = Uri.tryParse(requireValue(rawUrl, field: 'URL'));
    if (uri == null || !<String>{'http', 'https'}.contains(uri.scheme)) {
      throw ToolException('URL 必须以 http:// 或 https:// 开头');
    }
    final String normalizedMethod = method.toUpperCase();
    const Set<String> methods = <String>{
      'GET',
      'POST',
      'PUT',
      'PATCH',
      'DELETE',
      'HEAD'
    };
    if (!methods.contains(normalizedMethod))
      throw ToolException('不支持的 HTTP 方法：$method');
    final Map<String, String> headers = parseHeaders(rawHeaders);
    if (body.length > 1024 * 1024) throw ToolException('请求体不能超过 1 MB');
    final http.Client client = http.Client();
    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      final http.Request request = http.Request(normalizedMethod, uri)
        ..headers.addAll(headers)
        ..body = body;
      final http.StreamedResponse response =
          await client.send(request).timeout(const Duration(seconds: 15));
      final List<int> bytes = <int>[];
      bool truncated = false;
      await for (final List<int> chunk in response.stream) {
        final int remaining = 256 * 1024 - bytes.length;
        if (remaining <= 0) {
          truncated = true;
          break;
        }
        if (chunk.length > remaining) {
          bytes.addAll(chunk.take(remaining));
          truncated = true;
          break;
        }
        bytes.addAll(chunk);
      }
      return HttpResultData(
        method: normalizedMethod,
        url: uri.toString(),
        statusCode: response.statusCode,
        reasonPhrase: response.reasonPhrase,
        elapsed: stopwatch.elapsed,
        headers: response.headers,
        body: utf8.decode(bytes, allowMalformed: true),
        truncated: truncated,
      );
    } on TimeoutException {
      throw ToolException('HTTP 请求超时');
    } on SocketException catch (error) {
      throw ToolException('HTTP 请求失败：${error.message}');
    } finally {
      stopwatch.stop();
      client.close();
    }
  }

  Future<String> webSocketProbe(
      {required String rawUrl, String message = ''}) async {
    final Uri? uri = Uri.tryParse(requireValue(rawUrl, field: 'WebSocket URL'));
    if (uri == null || !<String>{'ws', 'wss'}.contains(uri.scheme)) {
      throw ToolException('WebSocket URL 必须以 ws:// 或 wss:// 开头');
    }
    WebSocketChannel? channel;
    try {
      final WebSocketChannel connected = WebSocketChannel.connect(uri);
      channel = connected;
      await connected.ready.timeout(const Duration(seconds: 8));
      if (message.isNotEmpty) connected.sink.add(message);
      final Object? response =
          await connected.stream.first.timeout(const Duration(seconds: 8));
      return response?.toString() ?? '(空消息)';
    } on TimeoutException {
      throw ToolException('WebSocket 连接或等待响应超时');
    } on Object catch (error) {
      throw ToolException('WebSocket 连接失败：$error');
    } finally {
      await channel?.sink.close();
    }
  }
}

Map<String, String> parseHeaders(String raw) {
  final Map<String, String> headers = <String, String>{};
  for (final String line in raw.split('\n')) {
    final String value = line.trim();
    if (value.isEmpty) continue;
    final int separator = value.indexOf(':');
    if (separator <= 0) throw ToolException('请求头格式应为 Name: Value');
    final String name = value.substring(0, separator).trim();
    final String content = value.substring(separator + 1).trim();
    if (name.isEmpty || content.isEmpty) throw ToolException('请求头名称和值不能为空');
    headers[name] = content;
  }
  return headers;
}
