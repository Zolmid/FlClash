abstract interface class ZolnitSessionVault {
  Future<String?> readAuthorization();

  Future<void> writeAuthorization(String authorization);

  Future<void> deleteAuthorization();
}

typedef ZolnitVerifiedIdentity = ({
  String origin,
  String authorizationDigest,
  String accountId,
  String accountUuid,
});

typedef ZolnitStoredSession = ({
  String? authorization,
  ZolnitVerifiedIdentity? identity,
});

abstract interface class ZolnitSessionIdentityVault
    implements ZolnitSessionVault {
  Future<ZolnitStoredSession> readSession();

  Future<void> writeVerifiedIdentity(ZolnitVerifiedIdentity identity);
}
