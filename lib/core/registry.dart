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
  ToolDefinition(
    id: 'subnet-splitter',
    title: '子网拆分规划',
    titleEn: 'Subnet Splitter',
    description: '把一个 IPv4 CIDR 按新前缀拆成等大小子网，最多生成 256 段。',
    category: ToolCategory.address,
    icon: Icons.call_split_outlined,
    fields: <ToolField>[
      ToolField(id: 'cidr', label: '父网段', initialValue: '10.0.0.0/16'),
      ToolField(id: 'prefix', label: '新前缀', initialValue: '24', keyboardType: TextInputType.number),
    ],
    run: _runSubnetSplitter,
  ),
  ToolDefinition(
    id: 'range-to-cidr',
    title: 'IP 范围转 CIDR',
    titleEn: 'Range to CIDR',
    description: '把起止 IPv4 地址转换为不重叠的最小 CIDR 列表。',
    category: ToolCategory.address,
    icon: Icons.swap_calls_outlined,
    fields: <ToolField>[
      ToolField(id: 'start', label: '起始地址', initialValue: '192.168.1.10'),
      ToolField(id: 'end', label: '结束地址', initialValue: '192.168.1.31'),
    ],
    run: _runRangeToCidr,
  ),
  ToolDefinition(
    id: 'cidr-aggregate',
    title: 'CIDR 聚合',
    titleEn: 'CIDR Aggregator',
    description: '合并输入中连续且对齐的相邻网段，减少路由条目数量。',
    category: ToolCategory.address,
    icon: Icons.merge_type_outlined,
    fields: <ToolField>[
      ToolField(id: 'cidrs', label: 'CIDR 列表', type: ToolFieldType.multiline, initialValue: '10.0.0.0/25\n10.0.0.128/25'),
    ],
    run: _runCidrAggregate,
  ),
  ToolDefinition(
    id: 'ip-converter',
    title: 'IPv4 进制转换',
    titleEn: 'IPv4 Converter',
    description: '查看 IPv4 的十进制整数、二进制和十六进制表示。',
    category: ToolCategory.address,
    icon: Icons.calculate_outlined,
    fields: <ToolField>[ToolField(id: 'ip', label: 'IPv4 地址', initialValue: '192.168.1.1')],
    run: _runIpConverter,
  ),
  ToolDefinition(
    id: 'wildcard-mask',
    title: '通配符掩码',
    titleEn: 'Wildcard Mask',
    description: '根据 CIDR 前缀计算 ACL/OSPF 常用的反掩码。',
    category: ToolCategory.address,
    icon: Icons.filter_alt_outlined,
    fields: <ToolField>[ToolField(id: 'prefix', label: '前缀长度', initialValue: '24', keyboardType: TextInputType.number)],
    run: _runWildcardMask,
  ),
  ToolDefinition(
    id: 'ip-inspector',
    title: 'IPv4 / IPv6 查看',
    titleEn: 'IP Inspector',
    description: '识别地址族、规范化地址并查看原始字节。',
    category: ToolCategory.address,
    icon: Icons.account_tree_outlined,
    fields: <ToolField>[ToolField(id: 'ip', label: 'IP 地址', initialValue: '2001:db8::1')],
    run: _runIpInspector,
  ),
  ToolDefinition(
    id: 'mac-normalizer',
    title: 'MAC 地址规范化',
    titleEn: 'MAC Normalizer',
    description: '统一冒号、短横线、点分格式并校验 MAC 地址。',
    category: ToolCategory.local,
    icon: Icons.devices_other_outlined,
    fields: <ToolField>[ToolField(id: 'mac', label: 'MAC 地址', initialValue: '00-11-22-33-44-55')],
    run: _runMacNormalizer,
  ),
  ToolDefinition(
    id: 'dns-propagation',
    title: 'DNS 多解析器对比',
    titleEn: 'DNS Propagation',
    description: '同时查询 Cloudflare、Google、AdGuard 并比较不同解析器结果。',
    category: ToolCategory.dns,
    icon: Icons.compare_arrows_outlined,
    fields: <ToolField>[
      ToolField(id: 'name', label: '域名', initialValue: 'example.com'),
      ToolField(id: 'type', label: '记录类型', type: ToolFieldType.select, initialValue: 'A', options: <String>['A', 'AAAA', 'CNAME', 'MX', 'NS', 'TXT']),
    ],
    run: _runDnsPropagation,
  ),
  ToolDefinition(
    id: 'rdap',
    title: 'RDAP 注册信息',
    titleEn: 'RDAP Lookup',
    description: '查询 IP 或域名的注册机构、状态和事件时间线。',
    category: ToolCategory.diagnostics,
    icon: Icons.badge_outlined,
    fields: <ToolField>[ToolField(id: 'target', label: 'IP 或域名', initialValue: '8.8.8.8')],
    run: _runRdap,
  ),
  ToolDefinition(
    id: 'tls-inspector',
    title: 'TLS 证书查看',
    titleEn: 'TLS Inspector',
    description: '建立 TLS 连接并查看证书主题、颁发者、有效期和 DER 大小。',
    category: ToolCategory.web,
    icon: Icons.verified_user_outlined,
    fields: <ToolField>[
      ToolField(id: 'host', label: '主机或 URL', initialValue: 'example.com'),
      ToolField(id: 'port', label: '端口', initialValue: '443', keyboardType: TextInputType.number),
    ],
    run: _runTlsInspector,
  ),
  ToolDefinition(
    id: 'http-status',
    title: 'HTTP 状态码参考',
    titleEn: 'HTTP Status Reference',
    description: '离线查询常见 HTTP 状态码、类别和处理建议。',
    category: ToolCategory.web,
    icon: Icons.rule_outlined,
    fields: <ToolField>[ToolField(id: 'code', label: '状态码', initialValue: '503', keyboardType: TextInputType.number)],
    run: _runHttpStatus,
  ),
  ToolDefinition(
    id: 'port-reference',
    title: '常用端口参考',
    titleEn: 'Port Reference',
    description: '离线查询常用服务端口、协议和安全建议。',
    category: ToolCategory.diagnostics,
    icon: Icons.list_alt_outlined,
    fields: <ToolField>[ToolField(id: 'port', label: '端口', initialValue: '443', keyboardType: TextInputType.number)],
    run: _runPortReference,
  ),
  ToolDefinition(
    id: 'headers-parser',
    title: 'HTTP 请求头分析',
    titleEn: 'Header Analyzer',
    description: '解析原始请求头并按字段展示，便于排查代理和 API 问题。',
    category: ToolCategory.web,
    icon: Icons.subject_outlined,
    fields: <ToolField>[ToolField(id: 'headers', label: '请求头', type: ToolFieldType.multiline, initialValue: 'Host: example.com\nAccept: application/json')],
    run: _runHeadersParser,
  ),
  ToolDefinition(
    id: 'curl-builder',
    title: 'cURL 命令生成',
    titleEn: 'cURL Builder',
    description: '从方法、URL、请求头和请求体生成可复制的 cURL 命令。',
    category: ToolCategory.web,
    icon: Icons.terminal_outlined,
    fields: <ToolField>[
      ToolField(id: 'method', label: '方法', type: ToolFieldType.select, initialValue: 'GET', options: <String>['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD']),
      ToolField(id: 'url', label: 'URL', initialValue: 'https://example.com/api'),
      ToolField(id: 'headers', label: '请求头', type: ToolFieldType.multiline, required: false, initialValue: 'Accept: application/json'),
      ToolField(id: 'body', label: '请求体', type: ToolFieldType.multiline, required: false),
    ],
    run: _runCurlBuilder,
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

Future<ToolResult> _runSubnetSplitter(Map<String, String> values) async {
  final int? prefix = int.tryParse(values['prefix']?.trim() ?? '');
  if (prefix == null) throw ToolException('新前缀必须是整数');
  final List<SubnetInfo> subnets = splitSubnet(values['cidr'] ?? '', prefix);
  return ToolResult(
    title: '子网拆分完成',
    summary: '生成 ${subnets.length} 个 /$prefix 子网',
    rows: <ResultRow>[
      ResultRow('首个子网', '${subnets.first.network}/$prefix'),
      ResultRow('最后子网', '${subnets.last.network}/$prefix'),
      ResultRow('每段可用主机', '${subnets.first.hostCount}'),
    ],
    panels: <ToolPanel>[
      ToolPanel(
        title: '子网列表',
        text: subnets.map((SubnetInfo subnet) => '${subnet.network}/$prefix').join('\n'),
      ),
    ],
  );
}

Future<ToolResult> _runRangeToCidr(Map<String, String> values) async {
  final List<String> cidrs = rangeToCidrs(values['start'] ?? '', values['end'] ?? '');
  return ToolResult(
    title: '范围转换完成',
    summary: '生成 ${cidrs.length} 个 CIDR',
    panels: <ToolPanel>[ToolPanel(title: 'CIDR 列表', text: cidrs.join('\n'))],
  );
}

Future<ToolResult> _runCidrAggregate(Map<String, String> values) async {
  final List<String> cidrs = aggregateCidrs(values['cidrs'] ?? '');
  return ToolResult(
    title: 'CIDR 聚合完成',
    summary: '聚合后 ${cidrs.length} 个网段',
    panels: <ToolPanel>[ToolPanel(title: '聚合结果', text: cidrs.join('\n'))],
  );
}

Future<ToolResult> _runIpConverter(Map<String, String> values) async {
  final IPv4Address address = IPv4Address.parse(values['ip'] ?? '');
  return ToolResult(
    title: 'IPv4 转换完成',
    rows: <ResultRow>[
      ResultRow('点分十进制', address.dotted),
      ResultRow('无符号整数', '${address.value}'),
      ResultRow('十六进制', '0x${ipv4Hex(address.dotted)}'),
      ResultRow('二进制', ipv4Binary(address.dotted)),
    ],
  );
}

Future<ToolResult> _runWildcardMask(Map<String, String> values) async {
  final int? prefix = int.tryParse(values['prefix']?.trim() ?? '');
  if (prefix == null) throw ToolException('前缀必须是整数');
  return ToolResult(
    title: '通配符掩码',
    rows: <ResultRow>[
      ResultRow('前缀', '/$prefix'),
      ResultRow('通配符掩码', wildcardMaskForPrefix(prefix)),
    ],
  );
}

Future<ToolResult> _runIpInspector(Map<String, String> values) async {
  final IpAddressInfo info = inspectIpAddress(values['ip'] ?? '');
  return ToolResult(
    title: '${info.type} 地址',
    rows: <ResultRow>[
      ResultRow('规范化地址', info.address),
      ResultRow('地址族', info.type),
      ResultRow('字节数', '${info.byteCount}'),
      ResultRow('原始字节', info.bytes),
    ],
  );
}

Future<ToolResult> _runMacNormalizer(Map<String, String> values) async {
  final String normalized = normalizeMac(values['mac'] ?? '');
  final String hex = normalized.replaceAll(':', '');
  return ToolResult(
    title: 'MAC 地址有效',
    rows: <ResultRow>[
      ResultRow('冒号格式', normalized),
      ResultRow('短横线格式', normalized.replaceAll(':', '-')),
      ResultRow('点分格式', '${hex.substring(0, 4)}.${hex.substring(4, 8)}.${hex.substring(8)}'),
    ],
  );
}

Future<ToolResult> _runDnsPropagation(Map<String, String> values) async {
  final List<DnsResolverResult> results = await _network.dnsPropagation(
    rawName: values['name'] ?? '',
    type: values['type'] ?? 'A',
  );
  final int successCount = results.where((DnsResolverResult item) => item.error == null).length;
  return ToolResult(
    title: 'DNS 解析器对比',
    summary: '$successCount/${results.length} 个解析器返回结果',
    rows: results
        .map((DnsResolverResult item) => ResultRow(
              item.resolver,
              item.error ?? (item.records.isEmpty ? '(无记录)' : item.records.join(', ')),
              mono: false,
            ))
        .toList(),
  );
}

Future<ToolResult> _runRdap(Map<String, String> values) async {
  final RdapResult result = await _network.rdapLookup(values['target'] ?? '');
  return ToolResult(
    title: 'RDAP 查询完成',
    rows: <ResultRow>[
      ResultRow('目标', result.target, mono: false),
      ResultRow('类型', result.kind),
      ResultRow('名称', result.name ?? '-'),
      ResultRow('句柄', result.handle ?? '-'),
      ResultRow('状态', result.status.isEmpty ? '-' : result.status.join(', '), mono: false),
      ResultRow('事件', result.events.isEmpty ? '-' : result.events.join('\n'), mono: false),
    ],
    panels: <ToolPanel>[ToolPanel(title: 'RDAP JSON', text: result.body)],
  );
}

Future<ToolResult> _runTlsInspector(Map<String, String> values) async {
  final TlsInfo info = await _network.inspectTls(
    rawHost: values['host'] ?? '',
    port: requirePort(values['port'] ?? '', fallback: 443),
  );
  return ToolResult(
    title: 'TLS 证书已读取',
    summary: '此工具为读取证书而接受无效证书，不代表证书可信。',
    rows: <ResultRow>[
      ResultRow('主机', '${info.host}:${info.port}'),
      ResultRow('Subject', info.subject, mono: false),
      ResultRow('Issuer', info.issuer, mono: false),
      ResultRow('生效时间', info.validFrom?.toIso8601String() ?? '-'),
      ResultRow('过期时间', info.validTo?.toIso8601String() ?? '-'),
      ResultRow('DER 大小', formatBytes(info.derLength)),
    ],
  );
}

Future<ToolResult> _runHttpStatus(Map<String, String> values) async {
  final int? code = int.tryParse(values['code']?.trim() ?? '');
  if (code == null || code < 100 || code > 599) {
    throw ToolException('HTTP 状态码必须是 100-599');
  }
  final String description = _httpStatusDescriptions[code] ?? '未收录的状态码';
  return ToolResult(
    title: 'HTTP $code',
    rows: <ResultRow>[
      ResultRow('类别', '${code ~/ 100}xx'),
      ResultRow('说明', description, mono: false),
      ResultRow('处理建议', _httpStatusAdvice(code), mono: false),
    ],
  );
}

Future<ToolResult> _runPortReference(Map<String, String> values) async {
  final int port = requirePort(values['port'] ?? '');
  final String? service = _commonPorts[port];
  return ToolResult(
    title: service == null ? '端口 $port' : '$port / $service',
    summary: service == null ? '本地参考表没有收录此端口' : '常见服务参考，不代表目标实际运行该服务。',
    rows: <ResultRow>[
      ResultRow('端口', '$port'),
      ResultRow('常见服务', service ?? '-'),
      ResultRow('传输', port == 53 ? 'TCP / UDP' : 'TCP'),
    ],
  );
}

Future<ToolResult> _runHeadersParser(Map<String, String> values) async {
  final Map<String, String> headers = parseHeaders(values['headers'] ?? '');
  return ToolResult(
    title: '请求头解析完成',
    summary: '共 ${headers.length} 个字段',
    rows: headers.entries
        .map((MapEntry<String, String> entry) => ResultRow(entry.key, entry.value, mono: false))
        .toList(),
  );
}

Future<ToolResult> _runCurlBuilder(Map<String, String> values) async {
  final String method = (values['method'] ?? 'GET').toUpperCase();
  final String url = requireValue(values['url'] ?? '', field: 'URL');
  final Map<String, String> headers = parseHeaders(values['headers'] ?? '');
  final List<String> parts = <String>['curl', '-i', '-X', method];
  for (final MapEntry<String, String> entry in headers.entries) {
    parts.add('-H');
    parts.add(_shellQuote('${entry.key}: ${entry.value}'));
  }
  final String body = values['body'] ?? '';
  if (body.isNotEmpty) {
    parts.add('--data-raw');
    parts.add(_shellQuote(body));
  }
  parts.add(_shellQuote(url));
  return ToolResult(title: 'cURL 命令已生成', panels: <ToolPanel>[ToolPanel(title: '命令', text: parts.join(' '))]);
}

String _shellQuote(String value) => "'${value.replaceAll("'", "'\\''")}'";

String _httpStatusAdvice(int code) {
  if (code >= 500) return '检查上游服务、应用日志、依赖和超时。';
  if (code >= 400) return '检查请求路径、参数、认证和权限。';
  if (code >= 300) return '检查 Location、缓存和重定向策略。';
  if (code >= 200) return '请求通常已成功，继续核对响应体和业务语义。';
  return '检查协议协商和客户端是否正确处理临时响应。';
}

const Map<int, String> _httpStatusDescriptions = <int, String>{
  100: 'Continue',
  101: 'Switching Protocols',
  200: 'OK',
  201: 'Created',
  202: 'Accepted',
  204: 'No Content',
  206: 'Partial Content',
  301: 'Moved Permanently',
  302: 'Found',
  304: 'Not Modified',
  307: 'Temporary Redirect',
  308: 'Permanent Redirect',
  400: 'Bad Request',
  401: 'Unauthorized',
  403: 'Forbidden',
  404: 'Not Found',
  405: 'Method Not Allowed',
  408: 'Request Timeout',
  409: 'Conflict',
  413: 'Payload Too Large',
  429: 'Too Many Requests',
  500: 'Internal Server Error',
  501: 'Not Implemented',
  502: 'Bad Gateway',
  503: 'Service Unavailable',
  504: 'Gateway Timeout',
};

const Map<int, String> _commonPorts = <int, String>{
  20: 'FTP data',
  21: 'FTP',
  22: 'SSH',
  23: 'Telnet',
  25: 'SMTP',
  53: 'DNS',
  67: 'DHCP server',
  68: 'DHCP client',
  80: 'HTTP',
  110: 'POP3',
  123: 'NTP',
  143: 'IMAP',
  161: 'SNMP',
  389: 'LDAP',
  443: 'HTTPS',
  445: 'SMB',
  514: 'Syslog',
  587: 'SMTP submission',
  636: 'LDAPS',
  853: 'DNS over TLS',
  993: 'IMAPS',
  995: 'POP3S',
  1433: 'Microsoft SQL Server',
  1883: 'MQTT',
  3306: 'MySQL',
  3389: 'RDP',
  5432: 'PostgreSQL',
  6379: 'Redis',
  8080: 'HTTP alternate',
  8443: 'HTTPS alternate',
};
