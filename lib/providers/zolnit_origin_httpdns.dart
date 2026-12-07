import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'zolnit_native_renewal.dart';

final zolnitOriginHttpDnsProvider = Provider<ZolnitOriginHttpDns?>((ref) {
  final address = ZolnitOriginHttpDns.bootstrapFromEnvironment();
  if (address == null || ownedDnsBinding == null) return null;
  final client = ZolnitOriginHttpDns(
    bootstrap: address,
    store: _OriginIdentityStore(ref.read(zolnitSecureStorageProvider)),
  );
  final renewal = Timer.periodic(const Duration(hours: 12), (_) {
    unawaited(client.refreshIfNeeded());
  });
  ref.onDispose(renewal.cancel);
  unawaited(client.refreshIfNeeded());
  return client;
});

final class _OriginIdentityStore implements ZolnitOriginIdentityStore {
  const _OriginIdentityStore(this.storage);

  static const _key = 'zolnit.origin.device-identity.v1';
  final FlutterSecureStorage storage;

  @override
  Future<String?> read() => storage.read(key: _key);

  @override
  Future<void> write(String value) => storage.write(key: _key, value: value);
}
