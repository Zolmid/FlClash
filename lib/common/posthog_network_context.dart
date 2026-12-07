import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:zolnit_client/zolnit_client.dart';

const posthogNetworkContextPath = '/_zolnit/network-context';
final _endpoint = Uri.https('link.zolmid.com', posthogNetworkContextPath);
const _unknown = {'ip_observation': 'unknown', 'ip_family': 'unknown'};

Map<String, Object> posthogNetworkFields(Map<String, Object?> fields) {
  if (fields['ip_observation'] != 'pre_vpn_edge') return _unknown;
  return {
    'ip_observation': 'pre_vpn_edge',
    'ip_family': switch (fields['ip_family']) {
      'ipv4' => 'ipv4',
      'ipv6' => 'ipv6',
      _ => 'unknown',
    },
    'country_code': ?_text(fields['country_code'], RegExp(r'^[A-Z]{2}$')),
    'region_code': ?_text(fields['region_code'], RegExp(r'^[A-Z0-9-]{1,12}$')),
    'region': ?_name(fields['region']),
    'city': ?_name(fields['city']),
    'source_as_organization': ?_name(fields['source_as_organization']),
    if (fields['source_asn'] case final int value
        when value > 0 && value <= 4294967295)
      'source_asn': value,
  };
}

String? _text(Object? input, RegExp pattern) =>
    input is String && pattern.hasMatch(input) ? input : null;

String? _name(Object? input) => _text(
  input,
  RegExp(r"^[\p{L}\p{M}][\p{L}\p{M}0-9 .()'’&-]{0,95}$", unicode: true),
);

Future<Map<String, Object>?> readPosthogNetworkContext(
  OwnedDnsResolver resolver,
) async {
  try {
    final client = IOClient(
      resolver.createHttpClient()
        ..connectionTimeout = const Duration(seconds: 2)
        ..findProxy = (_) => 'DIRECT',
    );
    try {
      return await fetchPosthogNetworkContext(client);
    } finally {
      client.close();
    }
  } catch (_) {
    return null;
  }
}

Future<Map<String, Object>?> fetchPosthogNetworkContext(
  http.Client client,
) async {
  try {
    return await _fetch(client).timeout(const Duration(seconds: 2));
  } catch (_) {
    return null;
  }
}

Future<Map<String, Object>?> _fetch(http.Client client) async {
  final response = await client.send(
    http.Request('GET', _endpoint)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json',
  );
  if (response.statusCode != 200) return null;
  final data = <int>[];
  await for (final chunk in response.stream) {
    if (data.length + chunk.length > 4096) return null;
    data.addAll(chunk);
  }
  final decoded = jsonDecode(utf8.decode(data));
  if (decoded is! Json || decoded['data'] is! Json) return null;
  final payload = decoded['data'] as Json;
  return posthogNetworkFields({...payload, 'ip_observation': 'pre_vpn_edge'});
}
