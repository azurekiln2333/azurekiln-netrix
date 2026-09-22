import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/core/models.dart';
import 'package:netrix/core/registry.dart';
import 'package:netrix/core/services/network_service.dart';

void main() {
  test('registers a unique id for every product tool', () {
    final Set<String> ids = kTools.map((tool) => tool.id).toSet();
    expect(kTools.length, 51);
    expect(ids.length, kTools.length);
    expect(kTools.map((tool) => tool.category).toSet().length,
        greaterThanOrEqualTo(6));
    for (final ToolDefinition tool in kTools) {
      expect(tool.id, matches(RegExp(r'^[a-z0-9-]+$')));
      expect(tool.run, isNotNull);
      final Set<String> fieldIds = tool.fields.map((field) => field.id).toSet();
      expect(fieldIds.length, tool.fields.length, reason: tool.id);
    }
  });

  test('parses one request header per line', () {
    expect(
      parseHeaders('Accept: application/json\nX-Debug: true'),
      <String, String>{'Accept': 'application/json', 'X-Debug': 'true'},
    );
    expect(() => parseHeaders('missing separator'), throwsException);
  });
}
