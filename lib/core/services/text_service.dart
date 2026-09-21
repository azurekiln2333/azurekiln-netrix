import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../models.dart';

String formatJson(String raw) {
  try {
    final Object? decoded = jsonDecode(requireValue(raw, field: 'JSON'));
    return const JsonEncoder.withIndent('  ').convert(decoded);
  } on FormatException catch (error) {
    throw ToolException('JSON 格式无效：${error.message}');
  }
}

String base64EncodeText(String raw) => base64Encode(utf8.encode(raw));

String base64DecodeText(String raw) {
  try {
    return utf8.decode(base64.decode(requireValue(raw, field: 'Base64')));
  } on FormatException {
    throw ToolException('Base64 内容无效');
  } on ArgumentError {
    throw ToolException('Base64 内容无效');
  }
}

String urlEncodeText(String raw) => Uri.encodeComponent(raw);

String urlDecodeText(String raw) {
  try {
    return Uri.decodeComponent(raw);
  } on FormatException {
    throw ToolException('URL 编码内容无效');
  }
}

String hexEncodeText(String raw) {
  final StringBuffer output = StringBuffer();
  for (final int byte in utf8.encode(raw)) {
    output.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return output.toString();
}

String hexDecodeText(String raw) {
  final String value =
      requireValue(raw, field: 'Hex').replaceAll(RegExp(r'\s+'), '');
  if (value.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(value)) {
    throw ToolException('Hex 内容必须是偶数位十六进制字符');
  }
  final List<int> bytes = <int>[];
  for (int i = 0; i < value.length; i += 2) {
    bytes.add(int.parse(value.substring(i, i + 2), radix: 16));
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw ToolException('Hex 内容不是有效的 UTF-8');
  }
}

String digestText(String raw, String algorithm) {
  final List<int> bytes = utf8.encode(raw);
  final Digest digest;
  switch (algorithm.toLowerCase()) {
    case 'md5':
      digest = md5.convert(bytes);
    case 'sha1':
      digest = sha1.convert(bytes);
    case 'sha256':
      digest = sha256.convert(bytes);
    case 'sha512':
      digest = sha512.convert(bytes);
    default:
      throw ToolException('不支持的摘要算法：$algorithm');
  }
  return digest.toString();
}

class JwtDecodeResult {
  const JwtDecodeResult(
      {required this.header,
      required this.payload,
      required this.hasSignature});

  final Map<String, dynamic> header;
  final Object? payload;
  final bool hasSignature;
}

JwtDecodeResult decodeJwt(String raw) {
  final List<String> parts = requireValue(raw, field: 'JWT').split('.');
  if (parts.length != 3)
    throw ToolException('JWT 必须包含 header、payload、signature 三段');
  Object decodePart(String value, String label) {
    try {
      final Uint8List bytes = base64Url.decode(base64Url.normalize(value));
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw ToolException('JWT $label 不是有效的 JSON');
    } on ArgumentError {
      throw ToolException('JWT $label 编码无效');
    }
  }

  final Object headerObject = decodePart(parts[0], 'header');
  if (headerObject is! Map<String, dynamic>) {
    throw ToolException('JWT header 必须是 JSON 对象');
  }
  return JwtDecodeResult(
    header: headerObject,
    payload: decodePart(parts[1], 'payload'),
    hasSignature: parts[2].isNotEmpty,
  );
}
