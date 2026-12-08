import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fl_clash/providers/zolnit_vault.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('identity shares the saved credential and its restoration gate', (
    tester,
  ) async {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    const authorization = 'Bearer stored';
    const authorizationKey = 'zolnit.session.authorization.v1';
    const identityKey = 'zolnit.session.verified-identity.v1';
    final digest = sha256.convert(utf8.encode(authorization)).toString();
    final stored = {authorizationKey: authorization};
    var allow = true;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final arguments = call.arguments as Map;
      final key = arguments['key'] as String;
      switch (call.method) {
        case 'read':
          return stored[key];
        case 'write':
          stored[key] = arguments['value'] as String;
        case 'delete':
          stored.remove(key);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final vault = SecureZolnitSessionVault(
      allowsRestore: (value) async => allow && value == authorization,
    );
    final identity = (
      origin: 'https://panel.example',
      authorizationDigest: digest,
      accountId: '2',
      accountUuid: 'fixture-uuid',
    );
    expect(await vault.readSession(), (
      authorization: authorization,
      identity: null,
    ));
    await vault.writeVerifiedIdentity(identity);
    expect(await vault.readSession(), (
      authorization: authorization,
      identity: identity,
    ));
    expect(await vault.readAuthorization(), authorization);
    expect(stored[authorizationKey], authorization);
    stored[identityKey] = '{';
    expect(await vault.readSession(), (
      authorization: authorization,
      identity: null,
    ));
    await vault.writeVerifiedIdentity(identity);
    allow = false;
    expect(await vault.readSession(), (authorization: null, identity: null));

    await vault.writeAuthorization('Bearer replacement');
    await vault.writeVerifiedIdentity(identity);
    expect(stored, {authorizationKey: 'Bearer replacement'});
    await vault.deleteAuthorization();
    expect(stored, isEmpty);
  });

  testWidgets('native retirement starts even while credential deletion waits', (
    tester,
  ) async {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final gate = Completer<void>();
    final deletionStarted = Completer<void>();
    var retirementStarted = false;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'delete');
      if ((call.arguments as Map)['key'] == 'zolnit.session.authorization.v1') {
        deletionStarted.complete();
        await gate.future;
      }
      return null;
    });
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
      messenger.setMockMethodCallHandler(channel, null);
    });
    final vault = SecureZolnitSessionVault(
      beforeDelete: () async {
        retirementStarted = true;
      },
    );
    final deletion = vault.deleteAuthorization();
    await tester.pump();
    expect(deletionStarted.isCompleted, isTrue);
    expect(retirementStarted, isTrue);
    gate.complete();
    await tester.pump();
    await deletion;
  });
}
