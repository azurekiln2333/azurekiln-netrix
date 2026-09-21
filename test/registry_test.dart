import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/core/registry.dart';
import 'package:netrix/core/services/network_service.dart';

void main() {
  test('registers a unique id for every product tool', () {
    final Set<String> ids = kTools.map((tool) => tool.id).toSet();
    expect(kTools.length, 17);
    expect(ids.length, kTools.length);
    expect(kTools.map((tool) => tool.category).toSet().length,
        greaterThanOrEqualTo(6));
  });

  test('parses one request header per line', () {
    expect(
      parseHeaders('Accept: application/json\nX-Debug: true'),
      <String, String>{'Accept': 'application/json', 'X-Debug': 'true'},
    );
    expect(() => parseHeaders('missing separator'), throwsException);
  });
}
