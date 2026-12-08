import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:zolnit_client/zolnit_client.dart';
import 'zolnit_native_renewal.dart';

final zolnitSessionVaultProvider = Provider<ZolnitSessionVault>((ref) {
  final native = ref.read(zolnitNativeRenewalClientProvider);
  return SecureZolnitSessionVault(
    storage: ref.read(zolnitSecureStorageProvider),
    beforeDelete: native.logout,
    allowsRestore: native.allowsRestoration,
  );
});

class SecureZolnitSessionVault implements ZolnitSessionIdentityVault {
  SecureZolnitSessionVault({
    FlutterSecureStorage? storage,
    this.beforeDelete,
    this.allowsRestore,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             mOptions: MacOsOptions(usesDataProtectionKeychain: false),
           );

  static const _key = 'zolnit.session.authorization.v1';
  static const _identityKey = 'zolnit.session.verified-identity.v1';
  final FlutterSecureStorage _storage;
  final Future<void> Function()? beforeDelete;
  final Future<bool> Function(String authorization)? allowsRestore;

  @override
  Future<void> deleteAuthorization() async {
    final retirement = Future<void>.sync(() async {
      await beforeDelete?.call();
    }).timeout(const Duration(seconds: 3), onTimeout: () {});
    await Future.wait([
      _storage.delete(key: _key),
      _storage.delete(key: _identityKey),
      retirement,
    ]);
  }

  @override
  Future<String?> readAuthorization() async {
    final authorization = await _storage.read(key: _key);
    if (authorization == null) return null;
    final allowed =
        await allowsRestore
            ?.call(authorization)
            .timeout(const Duration(seconds: 3)) ??
        true;
    return allowed ? authorization : null;
  }

  @override
  Future<ZolnitStoredSession> readSession() async {
    final authorization = await readAuthorization();
    if (authorization == null) return (authorization: null, identity: null);
    return (authorization: authorization, identity: await _readIdentity());
  }

  Future<ZolnitVerifiedIdentity?> _readIdentity() async {
    try {
      final value = await _storage
          .read(key: _identityKey)
          .timeout(const Duration(seconds: 2));
      if (value == null) return null;
      return switch (jsonDecode(value)) {
        {
          'origin': final String origin,
          'authorization_digest': final String digest,
          'account_id': final String account,
          'account_uuid': final String uuid,
        } =>
          (
            origin: origin,
            authorizationDigest: digest,
            accountId: account,
            accountUuid: uuid,
          ),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeVerifiedIdentity(ZolnitVerifiedIdentity identity) async {
    final authorization = await _storage.read(key: _key);
    if (authorization == null ||
        sha256.convert(utf8.encode(authorization)).toString() !=
            identity.authorizationDigest) {
      return;
    }
    await _storage.write(
      key: _identityKey,
      value: jsonEncode({
        'origin': identity.origin,
        'authorization_digest': identity.authorizationDigest,
        'account_id': identity.accountId,
        'account_uuid': identity.accountUuid,
      }),
    );
  }

  @override
  Future<void> writeAuthorization(String authorization) async {
    await _storage.delete(key: _identityKey);
    await _storage.write(key: _key, value: authorization);
  }
}
