import 'dart:convert';

import 'package:flutter/material.dart';

import 'models.dart';
import 'services/address_service.dart';
import 'services/network_service.dart';
import 'services/text_service.dart';

const NetworkService _network = NetworkService();

final List<ToolDefinition> kTools = <ToolDefinition>[
  ToolDefinition(
    id: 'reachability',
    title: '主机连通性',
    titleEn: 'TCP Reachability',
    description: '通过 TCP 连接测试主机和端口的可达性与耗时。',
    category: ToolCategory.diagnostics,
    icon: Icons.speed_outlined,
    fields: <ToolField>[
      ToolField(id: 'host', label: '主机或 URL', hint: 'example.com'),
      ToolField(
          id: 'port',
          label: '端口',
          initialValue: '443',
          keyboardType: TextInputType.number),
    ],
    run: _runReachability,
  ),
  ToolDefinition(
    id: 'port-check',
    title: 'TCP 端口检测',
    titleEn: 'TCP Port Check',
    description: '检查单个 TCP 端口是否接受连接。',
    category: ToolCategory.diagnostics,
    icon: Icons.power_outlined,
    fields: <ToolField>[
      ToolField(id: 'host', label: '主机或 URL', hint: 'example.com'),
      ToolField(
          id: 'port',
          label: '端口',
          initialValue: '80',
          keyboardType: TextInputType.number),
    ],
    run: _runPortCheck,
  ),
  ToolDefinition(
    id: 'port-scan',
    title: '端口批量探测',
    titleEn: 'Bounded Port Scan',
    description: '按端口列表或范围进行有限并发 TCP 探测，单次最多 256 个端口。',
    category: ToolCategory.diagnostics,
    icon: Icons.radar_outlined,
    fields: <ToolField>[
      ToolField(id: 'host', label: '主机或 URL', hint: '127.0.0.1'),
      ToolField(
          id: 'ports',
          label: '端口列表',
          initialValue: '22,80,443,8000-8003',
          hint: '22,80,8000-8010'),
    ],
    run: _runPortScan,
  ),
  ToolDefinition(
    id: 'hostname-lookup',
    title: '主机名解析',
    titleEn: 'Hostname Lookup',
    description: '使用系统解析器查看主机对应的 IPv4 和 IPv6 地址。',
    category: ToolCategory.dns,
    icon: Icons.travel_explore_outlined,
    fields: <ToolField>[
      ToolField(id: 'host', label: '域名或主机', hint: 'example.com')
    ],
    run: _runHostnameLookup,
  ),
  ToolDefinition(
    id: 'dns-record',
    title: 'DNS 记录查询',
    titleEn: 'DNS-over-HTTPS',
    description: '通过 Cloudflare DNS-over-HTTPS 查询常见记录类型。',
    category: ToolCategory.dns,
    icon: Icons.dns_outlined,
    fields: <ToolField>[
      ToolField(id: 'name', label: '域名或地址', hint: 'example.com'),
      ToolField(
        id: 'type',
        label: '记录类型',
        type: ToolFieldType.select,
        initialValue: 'A',
        options: <String>['A', 'AAAA', 'CNAME', 'MX', 'NS', 'TXT', 'PTR'],
      ),
    ],
    run: _runDnsRecord,
  ),
  ToolDefinition(
    id: 'subnet-calculator',
    title: 'IPv4 子网计算',
    titleEn: 'IPv4 CIDR Calculator',
    description: '计算网络地址、掩码、广播地址和可用主机范围。',
    category: ToolCategory.address,
    icon: Icons.account_tree_outlined,
    fields: <ToolField>[
      ToolField(id: 'cidr', label: 'CIDR 地址', initialValue: '192.168.1.42/24'),
    ],
    run: _runSubnet,
  ),
  ToolDefinition(
    id: 'public-ip',
    title: '公网 IP',
    titleEn: 'Public IP',
    description: '通过 ipify 查询当前网络出口看到的公网 IP。',
    category: ToolCategory.address,
    icon: Icons.public_outlined,
    fields: const <ToolField>[],
    run: _runPublicIp,
  ),
  ToolDefinition(
    id: 'local-interfaces',
    title: '本机网络接口',
    titleEn: 'Local Interfaces',
    description: '列出当前设备可见的网络接口和地址。',
    category: ToolCategory.local,
    icon: Icons.router_outlined,
    fields: const <ToolField>[],
    run: _runLocalInterfaces,
  ),
  ToolDefinition(
    id: 'http-request',
    title: 'HTTP 请求测试',
    titleEn: 'HTTP Request',
    description: '发送受限的 HTTP 请求并查看状态、响应头、耗时和响应体。',
    category: ToolCategory.web,
    icon: Icons.http_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'method',
          label: '方法',
          type: ToolFieldType.select,
          initialValue: 'GET',
          options: <String>['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD']),
      ToolField(id: 'url', label: 'URL', hint: 'https://example.com'),
      ToolField(
          id: 'headers',
          label: '请求头',
          type: ToolFieldType.multiline,
          required: false,
          hint: 'Accept: application/json'),
      ToolField(
          id: 'body',
          label: '请求体',
          type: ToolFieldType.multiline,
          required: false),
    ],
    run: _runHttpRequest,
  ),
  ToolDefinition(
    id: 'websocket',
    title: 'WebSocket 测试',
    titleEn: 'WebSocket Probe',
    description: '连接 WebSocket 服务，发送可选消息并等待一条响应。',
    category: ToolCategory.web,
    icon: Icons.cable_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'url',
          label: 'WebSocket URL',
          hint: 'wss://echo.websocket.events'),
      ToolField(
          id: 'message',
          label: '发送消息',
          required: false,
          initialValue: 'hello from Netrix'),
    ],
    run: _runWebSocket,
  ),
  ToolDefinition(
    id: 'url-parser',
    title: 'URL 解析',
    titleEn: 'URL Parser',
    description: '拆解 URL 的协议、主机、端口、路径、查询参数和片段。',
    category: ToolCategory.web,
    icon: Icons.link_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'url',
          label: 'URL',
          initialValue: 'https://example.com/path?query=1#section')
    ],
    run: _runUrlParser,
  ),
  ToolDefinition(
    id: 'json',
    title: 'JSON 格式化',
    titleEn: 'JSON Formatter',
    description: '校验 JSON 并输出缩进后的可读格式。',
    category: ToolCategory.text,
    icon: Icons.data_object_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'input',
          label: 'JSON',
          type: ToolFieldType.multiline,
          initialValue: '{"name":"Netrix","ok":true}')
    ],
    run: _runJson,
  ),
  ToolDefinition(
    id: 'base64',
    title: 'Base64 编解码',
    titleEn: 'Base64 Codec',
    description: '在 UTF-8 文本和 Base64 字符串之间转换。',
    category: ToolCategory.text,
    icon: Icons.swap_horiz_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'mode',
          label: '模式',
          type: ToolFieldType.select,
          initialValue: 'encode',
          options: <String>['encode', 'decode']),
      ToolField(id: 'input', label: '内容', type: ToolFieldType.multiline),
    ],
    run: _runBase64,
  ),
  ToolDefinition(
    id: 'url-codec',
    title: 'URL 编解码',
    titleEn: 'URL Codec',
    description: '对 URL 组件进行百分号编码或解码。',
    category: ToolCategory.text,
    icon: Icons.link_off_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'mode',
          label: '模式',
          type: ToolFieldType.select,
          initialValue: 'encode',
          options: <String>['encode', 'decode']),
      ToolField(id: 'input', label: '内容', type: ToolFieldType.multiline),
    ],
    run: _runUrlCodec,
  ),
  ToolDefinition(
    id: 'hex',
    title: 'Hex 编解码',
    titleEn: 'Hex Codec',
    description: '在 UTF-8 文本和十六进制字节之间转换。',
    category: ToolCategory.text,
    icon: Icons.code_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'mode',
          label: '模式',
          type: ToolFieldType.select,
          initialValue: 'encode',
          options: <String>['encode', 'decode']),
      ToolField(id: 'input', label: '内容', type: ToolFieldType.multiline),
    ],
    run: _runHex,
  ),
  ToolDefinition(
    id: 'digest',
    title: '摘要哈希',
    titleEn: 'Digest Hash',
    description: '计算 MD5、SHA-1、SHA-256 或 SHA-512 摘要。',
    category: ToolCategory.security,
    icon: Icons.fingerprint_outlined,
    fields: <ToolField>[
      ToolField(
          id: 'algorithm',
          label: '算法',
          type: ToolFieldType.select,
          initialValue: 'sha256',
          options: <String>['md5', 'sha1', 'sha256', 'sha512']),
      ToolField(id: 'input', label: '内容', type: ToolFieldType.multiline),
    ],
    run: _runDigest,
  ),
  ToolDefinition(
    id: 'jwt',
    title: 'JWT 查看器',
    titleEn: 'JWT Viewer',
    description: '本地解码 JWT 的 header 和 payload，不验证签名有效性。',
    category: ToolCategory.security,
    icon: Icons.key_outlined,
    fields: <ToolField>[
      ToolField(id: 'token', label: 'JWT', type: ToolFieldType.multiline)
    ],
    run: _runJwt,
  ),
];

Future<ToolResult> _runReachability(Map<String, String> values) async {
  final TcpProbe probe = await _network.tcpProbe(
    rawHost: values['host'] ?? '',
    port: requirePort(values['port'] ?? ''),
  );
  return ToolResult(
    title: '主机可达',
    summary: 'TCP 连接已建立；这不是 ICMP Ping。',
    rows: <ResultRow>[
      ResultRow('主机', probe.host, mono: false),
      ResultRow('端口', '${probe.port}'),
      ResultRow('解析地址', probe.address ?? '-'),
      ResultRow('连接耗时', formatDuration(probe.elapsed)),
    ],
  );
}

Future<ToolResult> _runPortCheck(Map<String, String> values) async {
  final int port = requirePort(values['port'] ?? '');
  final PortProbe probe =
      await _network.checkPort(rawHost: values['host'] ?? '', port: port);
  return ToolResult(
    title: probe.open ? '端口开放或接受连接' : '端口未接受连接',
    ok: probe.open,
    summary: '${values['host']}:$port',
    rows: <ResultRow>[
      ResultRow('端口', '$port'),
      ResultRow('耗时', formatDuration(probe.elapsed))
    ],
  );
}

Future<ToolResult> _runPortScan(Map<String, String> values) async {
  final List<PortProbe> probes = await _network.scanPorts(
    rawHost: values['host'] ?? '',
    ports: parsePortList(values['ports'] ?? ''),
  );
  final List<PortProbe> open =
      probes.where((PortProbe probe) => probe.open).toList();
  return ToolResult(
    title: '端口探测完成',
    summary: '开放或接受连接的端口：${open.length}/${probes.length}',
    rows: open.isEmpty
        ? <ResultRow>[const ResultRow('结果', '没有发现可连接端口', mono: false)]
        : open
            .map((PortProbe probe) =>
                ResultRow('${probe.port}', formatDuration(probe.elapsed)))
            .toList(),
    panels: <ToolPanel>[
      ToolPanel(
          title: '全部结果',
          text: probes
              .map((PortProbe probe) =>
                  '${probe.port}\t${probe.open ? 'open' : 'closed'}')
              .join('\n')),
    ],
  );
}

Future<ToolResult> _runHostnameLookup(Map<String, String> values) async {
  final List<dynamic> addresses =
      await _network.resolveHost(values['host'] ?? '');
  return ToolResult(
    title: '解析完成',
    summary: '共找到 ${addresses.length} 个地址',
    rows: addresses
        .map((dynamic address) => ResultRow('地址', address.address))
        .toList(),
  );
}

Future<ToolResult> _runDnsRecord(Map<String, String> values) async {
  final DnsRecordResult result = await _network.dnsOverHttps(
    rawName: values['name'] ?? '',
    type: values['type'] ?? 'A',
  );
  return ToolResult(
    title: '${result.type} 记录',
    summary:
        result.records.isEmpty ? '没有返回记录' : '返回 ${result.records.length} 条记录',
    rows: result.records
        .map((String value) => ResultRow('记录', value, mono: false))
        .toList(),
  );
}

Future<ToolResult> _runSubnet(Map<String, String> values) async {
  final SubnetInfo info = calculateSubnet(values['cidr'] ?? '');
  return ToolResult(
    title: '子网计算完成',
    rows: <ResultRow>[
      ResultRow('网络地址', info.network),
      ResultRow('前缀长度', '/${info.prefix}'),
      ResultRow('子网掩码', info.mask),
      ResultRow('广播地址', info.broadcast),
      ResultRow('首个主机', info.firstHost),
      ResultRow('最后主机', info.lastHost),
      ResultRow('可用主机数', '${info.hostCount}'),
    ],
  );
}

Future<ToolResult> _runPublicIp(Map<String, String> values) async {
  final String address = await _network.publicIp();
  return ToolResult(
      title: '公网 IP', rows: <ResultRow>[ResultRow('地址', address)]);
}

Future<ToolResult> _runLocalInterfaces(Map<String, String> values) async {
  final List<LocalInterfaceInfo> interfaces = await _network.localInterfaces();
  return ToolResult(
    title: '本机网络接口',
    rows: interfaces
        .map((LocalInterfaceInfo item) =>
            ResultRow(item.name, item.addresses.join(', ')))
        .toList(),
  );
}

Future<ToolResult> _runHttpRequest(Map<String, String> values) async {
  final HttpResultData response = await _network.httpRequest(
    method: values['method'] ?? 'GET',
    rawUrl: values['url'] ?? '',
    rawHeaders: values['headers'] ?? '',
    body: values['body'] ?? '',
  );
  return ToolResult(
    title: 'HTTP ${response.statusCode}',
    summary: response.reasonPhrase,
    rows: <ResultRow>[
      ResultRow('方法', response.method),
      ResultRow('状态码', '${response.statusCode}'),
      ResultRow('耗时', formatDuration(response.elapsed)),
      ResultRow('响应头', '${response.headers.length} 项'),
      if (response.truncated)
        const ResultRow('响应体', '已截断到 256 KB', mono: false),
    ],
    panels: <ToolPanel>[
      ToolPanel(
          title: '响应头',
          text: response.headers.entries
              .map((MapEntry<String, String> entry) =>
                  '${entry.key}: ${entry.value}')
              .join('\n')),
      ToolPanel(
          title: '响应体', text: response.body.isEmpty ? '(空)' : response.body),
    ],
  );
}

Future<ToolResult> _runWebSocket(Map<String, String> values) async {
  final String response = await _network.webSocketProbe(
    rawUrl: values['url'] ?? '',
    message: values['message'] ?? '',
  );
  return ToolResult(
      title: 'WebSocket 收到响应',
      panels: <ToolPanel>[ToolPanel(title: '消息', text: response)]);
}

Future<ToolResult> _runUrlParser(Map<String, String> values) async {
  final String raw = requireValue(values['url'] ?? '', field: 'URL');
  final Uri? uri = Uri.tryParse(raw);
  if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty)
    throw ToolException('URL 格式无效');
  return ToolResult(
    title: 'URL 解析完成',
    rows: <ResultRow>[
      ResultRow('协议', uri.scheme),
      ResultRow('主机', uri.host),
      ResultRow('端口', uri.hasPort ? '${uri.port}' : '(默认)'),
      ResultRow('路径', uri.path.isEmpty ? '/' : uri.path),
      ResultRow('查询', uri.query.isEmpty ? '(无)' : uri.query, mono: false),
      ResultRow('片段', uri.fragment.isEmpty ? '(无)' : uri.fragment, mono: false),
    ],
  );
}

Future<ToolResult> _runJson(Map<String, String> values) async {
  return ToolResult(title: 'JSON 有效', panels: <ToolPanel>[
    ToolPanel(title: '格式化结果', text: formatJson(values['input'] ?? ''))
  ]);
}

Future<ToolResult> _runBase64(Map<String, String> values) async {
  final bool encode = values['mode'] != 'decode';
  final String input = values['input'] ?? '';
  return ToolResult(
      title: encode ? 'Base64 编码完成' : 'Base64 解码完成',
      panels: <ToolPanel>[
        ToolPanel(
            title: '结果',
            text: encode ? base64EncodeText(input) : base64DecodeText(input))
      ]);
}

Future<ToolResult> _runUrlCodec(Map<String, String> values) async {
  final bool encode = values['mode'] != 'decode';
  final String input = values['input'] ?? '';
  return ToolResult(
      title: encode ? 'URL 编码完成' : 'URL 解码完成',
      panels: <ToolPanel>[
        ToolPanel(
            title: '结果',
            text: encode ? urlEncodeText(input) : urlDecodeText(input))
      ]);
}

Future<ToolResult> _runHex(Map<String, String> values) async {
  final bool encode = values['mode'] != 'decode';
  final String input = values['input'] ?? '';
  return ToolResult(
      title: encode ? 'Hex 编码完成' : 'Hex 解码完成',
      panels: <ToolPanel>[
        ToolPanel(
            title: '结果',
            text: encode ? hexEncodeText(input) : hexDecodeText(input))
      ]);
}

Future<ToolResult> _runDigest(Map<String, String> values) async {
  final String algorithm = values['algorithm'] ?? 'sha256';
  return ToolResult(title: '$algorithm 摘要完成', panels: <ToolPanel>[
    ToolPanel(title: '摘要', text: digestText(values['input'] ?? '', algorithm))
  ]);
}

Future<ToolResult> _runJwt(Map<String, String> values) async {
  final JwtDecodeResult result = decodeJwt(values['token'] ?? '');
  return ToolResult(
    title: 'JWT 已解码',
    summary: result.hasSignature ? '仅解码，不代表签名有效。' : '此 JWT 没有签名段。',
    panels: <ToolPanel>[
      ToolPanel(
          title: 'Header',
          text: const JsonEncoder.withIndent('  ').convert(result.header)),
      ToolPanel(
          title: 'Payload',
          text: const JsonEncoder.withIndent('  ').convert(result.payload)),
    ],
  );
}
