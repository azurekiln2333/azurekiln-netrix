import 'package:flutter/material.dart';

/// A single named value shown in a result key/value table.
class ResultRow {
  const ResultRow(this.label, this.value, {this.mono = true});

  final String label;
  final String value;
  final bool mono;
}

/// A secondary output panel, such as a response body or formatted JSON.
class ToolPanel {
  const ToolPanel({required this.title, required this.text});

  final String title;
  final String text;
}

/// An error with a message that can be shown directly to the user.
class ToolException implements Exception {
  ToolException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The outcome of running one network tool.
class ToolResult {
  const ToolResult({
    required this.title,
    this.summary,
    this.rows = const <ResultRow>[],
    this.panels = const <ToolPanel>[],
    this.ok = true,
    this.elapsed,
    this.error,
  });

  final String title;
  final String? summary;
  final List<ResultRow> rows;
  final List<ToolPanel> panels;
  final bool ok;
  final Duration? elapsed;
  final String? error;

  factory ToolResult.failure(String title, Object error, {Duration? elapsed}) {
    return ToolResult(
      title: title,
      ok: false,
      elapsed: elapsed,
      error: error is ToolException ? error.message : error.toString(),
    );
  }
}

/// The kind of editor used for a tool field.
enum ToolFieldType { text, multiline, select }

/// One validated input field rendered by the generic tool page.
class ToolField {
  const ToolField({
    required this.id,
    required this.label,
    this.hint,
    this.initialValue = '',
    this.required = true,
    this.type = ToolFieldType.text,
    this.keyboardType,
    this.obscureText = false,
    this.options = const <String>[],
  });

  final String id;
  final String label;
  final String? hint;
  final String initialValue;
  final bool required;
  final ToolFieldType type;
  final TextInputType? keyboardType;
  final bool obscureText;
  final List<String> options;
}

typedef ToolRunner = Future<ToolResult> Function(Map<String, String> values);

/// Product category shown on the home screen.
enum ToolCategory {
  diagnostics('诊断', Icons.monitor_heart_outlined),
  address('地址与子网', Icons.lan_outlined),
  dns('DNS 与域名', Icons.dns_outlined),
  web('Web 与 API', Icons.api_outlined),
  security('安全与密码', Icons.shield_outlined),
  text('文本与编码', Icons.text_fields_outlined),
  local('本机网络', Icons.router_outlined);

  const ToolCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Static description and execution contract for one toolbox tool.
class ToolDefinition {
  const ToolDefinition({
    required this.id,
    required this.title,
    required this.titleEn,
    required this.description,
    required this.category,
    required this.icon,
    required this.fields,
    required this.run,
  });

  final String id;
  final String title;
  final String titleEn;
  final String description;
  final ToolCategory category;
  final IconData icon;
  final List<ToolField> fields;
  final ToolRunner run;
}

String formatDuration(Duration? duration) {
  if (duration == null) return '-';
  final int milliseconds = duration.inMilliseconds;
  if (milliseconds < 1000) return '$milliseconds ms';
  return '${(milliseconds / 1000).toStringAsFixed(2)} s';
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String requireValue(String raw, {String field = '输入'}) {
  final String value = raw.trim();
  if (value.isEmpty) throw ToolException('$field不能为空');
  return value;
}

String requireHost(String raw, {String field = '主机'}) {
  final String value = requireValue(raw, field: field);
  if (value.contains(RegExp(r'\s'))) {
    throw ToolException('$field不能包含空格');
  }
  return value;
}

String hostFromInput(String raw) {
  final String value = requireHost(raw);
  final Uri? uri = value.contains('://') ? Uri.tryParse(value) : null;
  if (uri != null) {
    if (uri.host.isEmpty) throw ToolException('无法解析 URL：$value');
    return uri.host;
  }
  final String withoutPath = value.split('/').first;
  if (withoutPath.startsWith('[') && withoutPath.contains(']')) {
    return withoutPath.substring(1, withoutPath.indexOf(']'));
  }
  final int colon = withoutPath.lastIndexOf(':');
  if (colon > 0 && int.tryParse(withoutPath.substring(colon + 1)) != null) {
    return withoutPath.substring(0, colon);
  }
  return withoutPath;
}

int requirePort(String raw, {int fallback = 80}) {
  final String value = raw.trim();
  if (value.isEmpty) return fallback;
  final int? port = int.tryParse(value);
  if (port == null || port < 1 || port > 65535) {
    throw ToolException('端口必须是 1-65535 之间的整数');
  }
  return port;
}

List<int> parsePortList(String raw, {int limit = 256}) {
  final Set<int> ports = <int>{};
  for (final String chunk in raw.split(RegExp(r'[,\s]+'))) {
    if (chunk.isEmpty) continue;
    if (chunk.contains('-')) {
      final List<String> parts = chunk.split('-');
      if (parts.length != 2) throw ToolException('无法解析端口段：$chunk');
      final int? start = int.tryParse(parts[0]);
      final int? end = int.tryParse(parts[1]);
      if (start == null ||
          end == null ||
          start < 1 ||
          end > 65535 ||
          start > end) {
        throw ToolException('端口段超出范围：$chunk');
      }
      for (int port = start; port <= end; port++) {
        ports.add(port);
        if (ports.length > limit) throw ToolException('端口数量不能超过 $limit');
      }
    } else {
      final int? port = int.tryParse(chunk);
      if (port == null || port < 1 || port > 65535) {
        throw ToolException('无法解析端口：$chunk');
      }
      ports.add(port);
      if (ports.length > limit) throw ToolException('端口数量不能超过 $limit');
    }
  }
  if (ports.isEmpty) throw ToolException('没有解析到任何端口');
  return ports.toList()..sort();
}
