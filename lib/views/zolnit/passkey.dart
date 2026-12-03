import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:zolnit_client/zolnit_client.dart';

class ZolnitPasskey {
  static const _channel = MethodChannel('com.zolmid.zolnit/passkey');

  static Future<bool> available() async {
    try {
      return await _channel.invokeMethod<bool>('available') == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<Json> authorize(Json options) async {
    try {
      final raw = await _channel.invokeMethod<String>(
        'get',
        jsonEncode(options),
      );
      if (raw == null || raw.length > 24000) {
        throw const ClientFailure('passkey_rejected');
      }
      final credential = jsonDecode(raw);
      if (credential is! Json) throw const ClientFailure('passkey_rejected');
      return credential;
    } on PlatformException catch (error) {
      throw ClientFailure(
        error.code == 'cancelled' ? 'passkey_cancelled' : 'passkey_rejected',
      );
    } on MissingPluginException {
      throw const ClientFailure('passkey_rejected');
    } on FormatException {
      throw const ClientFailure('passkey_rejected');
    }
  }
}
