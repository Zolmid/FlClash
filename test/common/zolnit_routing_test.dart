import 'dart:io';
import 'dart:convert';

import 'package:fl_clash/common/yaml.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/common/zolnit_routing.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zolnit_client/zolnit_client.dart';

import '../../packages/zolnit_client/test/routing_fixture.dart';
import '../../packages/zolnit_client/test/client_bundle_fixture.dart';

void main() {
  Map group(Map config, String name) => (config['proxy-groups'] as List)
      .cast<Map>()
      .singleWhere((g) => g['name'] == name);

  test(
    '24 authorized routes can be verified for AI and media keeps its qualifications',
    () {
      final raw =
          (jsonDecode(
                File(
                  'packages/zolnit_client/test/fixtures/authorized24-qualified4.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>)['data'];
      final bundle = ZolnitClientBundle.parse(raw, now: bundleTime(1001));
      final prepared = prepareClientBundleConfiguration((
        bundle: bundle,
        now: bundleTime(1001),
        automaticAllowed: true,
      ));
      expect(bundle.outbounds, hasLength(24));
      final selector = group(
        prepared.config,
        'zn.group.187b88cd44e46d10201e1d86',
      );
      final signedSelector = group(
        loadPlainYaml(bundle.document) as Map,
        'zn.group.187b88cd44e46d10201e1d86',
      );
      final signedMembers = signedSelector['proxies'] as List;
      final automatic = group(prepared.config, 'zn.default.auto');
      expect(selector['proxies'], ['zn.default.auto', ...signedMembers]);
      expect(automatic['type'], 'select');
      expect(automatic['proxies'], [
        'REJECT',
        ...signedMembers.where((name) => name != 'DIRECT'),
      ]);
      for (final service in prepared.manifest!.services) {
        expect(prepared.engine!.candidates(service.route.id), hasLength(4));
        expect(
          prepared.engine!
              .candidates(service.route.id)
              .map((n) => n.countryCode),
          unorderedEquals(['US', 'US', 'JP', 'JP']),
        );
        final manual = group(prepared.config, service.manualGroup)['proxies'];
        if (service.route.isAi) {
          expect(manual.take(2), ['DIRECT', 'REJECT']);
          expect(
            manual.skip(2),
            unorderedEquals(
              bundle.outbounds.map((outbound) => outbound.proxyName),
            ),
          );
        } else {
          expect(manual, hasLength(25));
        }
        expect(
          group(prepared.config, service.route.groupName)['proxies'],
          hasLength(service.route.isAi ? 25 : 5),
        );
      }
    },
  );

  test('applied endpoint follows actual nested members and rejects cycles', () {
    const groups = [
      Group(
        name: 'policy',
        type: GroupType.Selector,
        now: 'nested',
        all: [Proxy(name: 'nested', type: 'Selector')],
      ),
      Group(
        name: 'nested',
        type: GroupType.Selector,
        now: 'us',
        all: [Proxy(name: 'us', type: 'Vless')],
      ),
    ];
    expect(zolnitAppliedRoute(groups, 'policy'), 'us');
    expect(
      zolnitAppliedRoute([
        groups.first,
        groups.last.copyWith(now: 'foreign'),
      ], 'policy'),
      isNull,
    );
    expect(
      zolnitAppliedRoute([
        groups.first,
        groups.last.copyWith(
          now: 'policy',
          all: [const Proxy(name: 'policy', type: 'Selector')],
        ),
      ], 'policy'),
      isNull,
    );
  });

  test(
    'bundle application binds long qualification and preserves manual nodes on config change',
    () {
      final raw = clientBundleFixture();
      final nodes = raw['routing']['nodes'] as List;
      raw['routing']['nodes'] = [nodes.last];
      final egress = nodes.last['final_egress'] as Map;
      final outbound = (raw['outbounds'] as List).last as Map;
      final fingerprint = List.filled(64, 'a').join();
      egress['source'] = 'operator_allowlist';
      egress['configuration_fingerprint'] = fingerprint;
      outbound['configuration_fingerprint'] = fingerprint;
      PreparedZolnitRouting compile() {
        final bundle = ZolnitClientBundle.parse(raw, now: bundleTime(1001));
        return prepareClientBundleConfiguration((
          bundle: bundle,
          now: bundleTime(1001),
          automaticAllowed: true,
        ));
      }

      final qualified = compile();
      expect(qualified.manifest!.nodes.single.id, outbound['id']);
      expect(
        group(qualified.config, 'zn.service.ai.auto')['proxies'],
        contains(outbound['proxy_name']),
      );
      outbound['configuration_fingerprint'] = List.filled(64, 'b').join();
      final unknown = compile();
      expect(unknown.manifest!.nodes, isEmpty);
      expect(unknown.engine!.candidates('ai'), isEmpty);
      final verificationPool =
          group(unknown.config, 'zn.service.ai.auto')['proxies'] as List;
      expect(verificationPool.first, 'REJECT');
      expect(
        verificationPool.skip(1),
        unorderedEquals(
          (raw['outbounds'] as List).map((node) => node['proxy_name']),
        ),
      );
      expect(
        group(unknown.config, 'zn.service.ai.manual')['proxies'],
        contains(outbound['proxy_name']),
      );
      expect(
        group(unknown.config, 'zn.service.ai.manual')['proxies'],
        contains('DIRECT'),
      );
    },
  );

  test(
    'managed groups preserve rule targets and separate automatic from manual candidates',
    () {
      final source = routingFixture();
      final prepared = prepareZolnitRouting(source);
      final config = prepared.config;
      expect(config['rules'], source['rules']);
      expect(config['mode'], 'rule');
      expect(group(config, 'AI 服务')['proxies'], ['AI 自动', 'AI 手动', 'DIRECT']);
      expect(group(config, 'AI 自动')['type'], 'select');
      expect(group(config, 'AI 自动')['proxies'], [
        'REJECT',
        'us-exit',
        'jp-exit',
      ]);
      expect(group(config, 'AI 手动')['proxies'], [
        'hk-exit',
        'us-exit',
        'jp-exit',
        'DIRECT',
      ]);
      expect(group(config, '影音自动')['proxies'], [
        'REJECT',
        'hk-exit',
        'us-exit',
        'jp-exit',
      ]);
      expect(group(config, '节点选择')['type'], 'url-test');
      expect(group(config, '节点选择')['proxies'], contains('hk-exit'));
      expect(group(source, 'AI 服务')['proxies'], ['节点选择', 'DIRECT']);
    },
  );

  test(
    'legacy and invalid manifests cannot inherit AI from the shared pool',
    () {
      for (final metadata in [
        null,
        {'version': 99},
      ]) {
        final source = routingFixture()..[routingManifestKey] = metadata;
        final prepared = prepareZolnitRouting(source);
        expect(prepared.manifest, isNull);
        expect(group(prepared.config, 'AI 服务')['proxies'], [
          'REJECT',
          'AI 服务 · 手动',
          'DIRECT',
        ]);
        expect(group(prepared.config, 'AI 服务 · 手动')['type'], 'select');
        expect(group(prepared.config, '海外影音')['proxies'], ['节点选择', 'DIRECT']);
        expect(prepared.config['rules'], source['rules']);
      }
    },
  );

  test('ambiguous outbound names disable automatic processing', () {
    final source = routingFixture();
    (source['proxies'] as List).add({'name': 'us-exit', 'type': 'ss'});
    final prepared = prepareZolnitRouting(source);
    expect(prepared.manifest, isNull);
    expect(group(prepared.config, 'AI 服务')['proxies'], isNot(contains('节点选择')));
  });

  test(
    'an existing fallback-name group is never trusted as a manual-only path',
    () {
      final source = routingFixture()..remove(routingManifestKey);
      (source['proxy-groups'] as List).add({
        'name': 'AI 服务 · 手动',
        'type': 'url-test',
        'proxies': ['hk-exit'],
      });
      expect(group(prepareZolnitRouting(source).config, 'AI 服务')['proxies'], [
        'REJECT',
        'DIRECT',
      ]);
    },
  );
  test(
    'a manifest covering only media cannot leave the legacy AI inheritance active',
    () {
      final source = routingFixture();
      final raw = source[routingManifestKey] as Map;
      (raw['services'] as List).removeAt(0);
      for (final node in raw['nodes'] as List) {
        node['services'] = ['media'];
      }
      final prepared = prepareZolnitRouting(source);
      expect(prepared.manifest, isNotNull);
      expect(group(prepared.config, 'AI 服务')['proxies'], [
        'REJECT',
        'AI 服务 · 手动',
        'DIRECT',
      ]);
      expect(group(prepared.config, '海外影音')['proxies'], [
        '影音自动',
        '影音手动',
        'DIRECT',
      ]);
    },
  );
  test(
    'custom aliases of pseudo proxies and unknown types never become automatic nodes',
    () {
      for (final type in [
        'direct',
        'dns',
        'reject',
        'reject-drop',
        'pass',
        'pass-rule',
        'compatible',
        'rematch',
        'select',
        'url-test',
        'unknown',
        null,
      ]) {
        final source = routingFixture();
        (source['proxies'] as List).add({
          'name': 'looks-like-US',
          'type': type,
        });
        final raw = source[routingManifestKey] as Map;
        (raw['nodes'] as List).add({
          'id': 'pseudo',
          'proxy_name': 'looks-like-US',
          'final_egress': {
            'country': 'US',
            'source': 'operator_verified',
            'verified': true,
          },
          'failure_domain': 'pseudo-domain',
          'services': ['ai', 'media'],
          'enabled': true,
          'revision': 'v1',
        });
        final result = prepareZolnitRouting(source);
        expect(
          result.manifest!.nodes.map((n) => n.id),
          isNot(contains('pseudo')),
        );
        expect(
          group(result.config, 'AI 自动')['proxies'],
          isNot(contains('looks-like-US')),
        );
        expect(
          group(result.config, 'AI 手动')['proxies'],
          contains('looks-like-US'),
        );
      }
      for (final type in [
        'ss',
        'Shadowsocks',
        'vless',
        'Vless',
        'socks5',
        'Socks5',
        'hysteria2',
        'Hysteria2',
      ]) {
        expect(isSmartRoutingProxyType(type), isTrue);
      }
    },
  );

  test(
    'credential-free fixture compiles to independent selectors for the real Core',
    () async {
      final fixture =
          jsonDecode(
                await File(
                  'packages/zolnit_client/test/fixtures/routing-core-offline.json',
                ).readAsString(),
              )
              as Map;
      final source = Map<String, dynamic>.from(fixture['connection'] as Map);
      final prepared = prepareZolnitRouting(
        source,
        routingMetadata: fixture['routing'],
      );
      expect(prepared.manifest!.services.map((s) => s.route.id), [
        'ai',
        'media',
      ]);
      expect(group(prepared.config, 'zn.service.ai.auto')['proxies'], [
        'REJECT',
        'zn.node.socks5.2',
        'zn.node.socks5.3',
      ]);
      expect(group(prepared.config, 'zn.service.media.auto')['proxies'], [
        'REJECT',
        'zn.node.socks5.1',
        'zn.node.socks5.2',
        'zn.node.socks5.3',
      ]);
      expect(prepared.config['rules'], source['rules']);
      expect(
        loadPlainYaml(
          await File(
            'test/fixtures/zolnit-routing-compiled.yaml',
          ).readAsString(),
        ),
        prepared.config,
      );
      final output = Platform.environment['ZOLNIT_ROUTING_CONFIG'];
      if (output != null) {
        final target = File(output);
        final parent = await target.parent.resolveSymbolicLinks();
        final roots = [
          await Directory.systemTemp.resolveSymbolicLinks(),
          await Directory('/private/tmp').resolveSymbolicLinks(),
        ];
        if (!roots.any(
          (root) => parent.startsWith(root + Platform.pathSeparator),
        )) {
          throw ArgumentError('Routing acceptance output must be temporary');
        }
        await target.writeAsString(yaml.encode(prepared.config), flush: true);
      }
    },
  );
}
