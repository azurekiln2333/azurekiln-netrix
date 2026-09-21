import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/core/models.dart';
import 'package:netrix/core/services/address_service.dart';
import 'package:netrix/core/services/text_service.dart';

void main() {
  group('input validation', () {
    test('normalizes a host with a URL and port', () {
      expect(hostFromInput('https://example.com:8443/path'), 'example.com');
      expect(requirePort('', fallback: 443), 443);
      expect(parsePortList('80, 443, 8000-8002'),
          <int>[80, 443, 8000, 8001, 8002]);
    });

    test('rejects an oversized port list', () {
      expect(
        () => parsePortList('1-257'),
        throwsA(isA<ToolException>()),
      );
    });
  });

  group('IPv4 and subnet calculations', () {
    test('calculates a /24 subnet', () {
      final SubnetInfo subnet = calculateSubnet('192.168.1.42/24');
      expect(subnet.network, '192.168.1.0');
      expect(subnet.broadcast, '192.168.1.255');
      expect(subnet.firstHost, '192.168.1.1');
      expect(subnet.lastHost, '192.168.1.254');
      expect(subnet.hostCount, 254);
      expect(subnet.mask, '255.255.255.0');
    });

    test('handles /31 without producing a negative host count', () {
      final SubnetInfo subnet = calculateSubnet('10.0.0.8/31');
      expect(subnet.hostCount, 2);
      expect(subnet.firstHost, '10.0.0.8');
      expect(subnet.lastHost, '10.0.0.9');
    });
  });

  group('text services', () {
    test('round trips common encodings', () {
      const String value = 'Netrix 网络';
      expect(base64DecodeText(base64EncodeText(value)), value);
      expect(urlDecodeText(urlEncodeText(value)), value);
      expect(hexDecodeText(hexEncodeText(value)), value);
    });

    test('formats JSON and creates a stable digest', () {
      expect(formatJson('{"name":"netrix","enabled":true}'),
          contains('"name": "netrix"'));
      expect(
        digestText('hello', 'sha256'),
        '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
      );
    });

    test('decodes JWT header and payload without verifying signature', () {
      const String token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
          'eyJzdWIiOiIxMjMiLCJyb2xlIjoidmlld2VyIn0.signature';
      final JwtDecodeResult result = decodeJwt(token);
      expect(result.header['alg'], 'HS256');
      expect((result.payload! as Map<String, dynamic>)['role'], 'viewer');
      expect(result.hasSignature, isTrue);
    });
  });
}
