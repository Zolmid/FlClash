const zolnitTotpLoginPath = '/api/v1/zolnit-security/login/totp';
const zolnitPasskeyStartPath = '/api/v1/zolnit-security/login/passkey/start';
const zolnitPasskeyFinishPath = '/api/v1/zolnit-security/login/passkey/finish';
const zolnitPasskeyAppPath = '/api/v1/zolnit-security/login/passkey/app';
const zolnitSecurityOrigin = 'https://link.zolmid.com';

String? zolnitOriginLoginMode(Uri uri, String method) {
  if (method != 'POST' ||
      uri.origin != zolnitSecurityOrigin ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.hasQuery) {
    return null;
  }
  return switch (uri.path) {
    '/api/v1/passport/auth/login' => 'password',
    zolnitTotpLoginPath => 'totp',
    _ => null,
  };
}

bool isZolnitSecurityLoginOrigin(Uri uri, String method, String value) =>
    method == 'POST' &&
    uri.origin == zolnitSecurityOrigin &&
    const {
      zolnitTotpLoginPath,
      zolnitPasskeyStartPath,
      zolnitPasskeyFinishPath,
    }.contains(uri.path) &&
    !uri.hasQuery &&
    value == zolnitSecurityOrigin;

final _flowPattern = RegExp(r'^[A-Za-z0-9_-]{43}$');

bool isZolnitSecurityFlow(String value) =>
    value.length == 43 && _flowPattern.hasMatch(value);
