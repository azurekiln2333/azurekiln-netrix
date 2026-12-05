import 'package:flutter_test/flutter_test.dart';

import 'package:netrix/core/models.dart';
import 'package:netrix/core/services/address_service.dart';
import 'package:netrix/core/services/advanced_service.dart';
import 'package:netrix/core/services/network_service.dart';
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

    test('splits and aggregates aligned CIDR blocks', () {
      expect(splitSubnet('10.0.0.0/16', 24), hasLength(256));
      expect(
        aggregateCidrs('10.0.0.0/25 10.0.0.128/25'),
        <String>['10.0.0.0/24'],
      );
      expect(
        rangeToCidrs('192.168.1.10', '192.168.1.15'),
        <String>['192.168.1.10/31', '192.168.1.12/30'],
      );
    });

    test('formats masks, IPv4 representations, IPv6, and MAC addresses', () {
      expect(wildcardMaskForPrefix(24), '0.0.0.255');
      expect(ipv4Binary('192.168.1.1'), '11000000101010000000000100000001');
      expect(ipv4Hex('192.168.1.1'), 'c0a80101');
      expect(inspectIpAddress('2001:db8::1').type, 'IPv6');
      expect(normalizeMac('0011.2233.4455'), '00:11:22:33:44:55');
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

  group('advanced network services', () {
    test('checks IPv4 membership and produces reverse DNS names', () {
      expect(ipv4InCidr('192.168.1.42', '192.168.1.0/24'), isTrue);
      expect(ipv4InCidr('192.168.2.42', '192.168.1.0/24'), isFalse);
      expect(reverseDnsName('192.0.2.1'), '1.2.0.192.in-addr.arpa');
      expect(
        reverseDnsName('2001:db8::1'),
        '1.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.8.b.d.0.1.0.0.2.ip6.arpa',
      );
    });

    test('validates DNS names and parses duplicate query keys', () {
      final DnsNameInfo name = inspectDnsName('Api.Example.com.');
      expect(name.name, 'api.example.com.');
      expect(name.labels, <String>['api', 'example', 'com']);
      expect(name.isFullyQualified, isTrue);

      final List<QueryParameter> query =
          parseQueryString('q=netrix&page=1&page=2');
      expect(query.map((QueryParameter item) => item.value).toList(),
          <String>['netrix', '1', '2']);
      expect(buildQueryString('q=network toolbox\npage=1'),
          'q=network%20toolbox&page=1');
      expect(
          () => parseQueryString('broken=%ZZ'), throwsA(isA<ToolException>()));
    });

    test('parses HTTP metadata and credentials', () {
      final ContentTypeInfo contentType =
          inspectContentType('Application/JSON; charset=utf-8');
      expect(contentType.mediaType, 'application/json');
      expect(contentType.charset, 'utf-8');
      expect(
        parseCacheControl('public, max-age=3600')
            .map((HeaderPair item) => item.name)
            .toList(),
        <String>['public', 'max-age'],
      );
      expect(
        parseCookieHeader('session=abc; theme=dark')
            .map((HeaderPair item) => item.name)
            .toList(),
        <String>['session', 'theme'],
      );
      expect(basicAuthHeader('netrix', 'secret'), 'Basic bmV0cml4OnNlY3JldA==');
    });

    test('converts timestamps, masks, ports, and IPv4 scopes', () {
      final TimestampInfo timestamp = parseUnixTimestamp('1720000000');
      expect(timestamp.unit, 'seconds');
      expect(timestamp.dateTime.isUtc, isTrue);
      expect(maskFromPrefix('24').mask, '255.255.255.0');
      expect(maskFromPrefix('24').wildcard, '0.0.0.255');
      expect(prefixFromMask('255.255.255.0').prefix, 24);
      expect(parsePortRange('8000-8080').count, 81);
      expect(classifyIpv4('10.1.2.3').scope, '私有地址');
      expect(parseHttpDate('Tue, 15 Nov 1994 08:12:31 GMT').year, 1994);
      expect(joinHttpUrl('https://example.com/api/', 'v1/status'),
          'https://example.com/api/v1/status');
    });

    test('rejects invalid bounded inputs', () {
      expect(() => inspectDnsName('-invalid.example'),
          throwsA(isA<ToolException>()));
      expect(
          () => prefixFromMask('255.0.255.0'), throwsA(isA<ToolException>()));
      expect(() => parsePortRange('1-4097'), throwsA(isA<ToolException>()));
      expect(() => basicAuthHeader('user:name', 'secret'),
          throwsA(isA<ToolException>()));
    });
  });

  group('local network and host scan bounds', () {
    test('groups interface addresses by IP version', () {
      const LocalInterfaceInfo info = LocalInterfaceInfo(
        name: 'lan0',
        addresses: <String>['192.168.1.10', 'fe80::1', '2001:db8::10'],
      );
      expect(info.ipv4Addresses, <String>['192.168.1.10']);
      expect(info.ipv6Addresses, <String>['fe80::1', '2001:db8::10']);
    });

    test('rejects public and oversized host scan ranges before probing', () {
      const NetworkService service = NetworkService();
      expect(
        () => service.scanHosts(
          rawCidr: '8.8.8.0/24',
          ports: <int>[443],
        ),
        throwsA(isA<ToolException>()),
      );
      expect(
        () => service.scanHosts(
          rawCidr: '192.168.0.0/16',
          ports: <int>[443],
        ),
        throwsA(isA<ToolException>()),
      );
    });
  });
}
