import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

final class PosthogDartError {
  PosthogDartError._(this.fingerprint, this._exception);

  factory PosthogDartError.capture(
    Object error,
    StackTrace? stack, {
    required bool framework,
  }) {
    final category = switch (error) {
      FlutterError() => 'FlutterError',
      RangeError() => 'RangeError',
      ArgumentError() => 'ArgumentError',
      StateError() => 'StateError',
      TypeError() => 'TypeError',
      UnsupportedError() => 'UnsupportedError',
      TimeoutException() => 'TimeoutException',
      FormatException() => 'FormatException',
      _ => 'DartError',
    };
    final frames = <Map<String, Object>>[];
    for (final line
        in const LineSplitter().convert(stack?.toString() ?? '').take(32)) {
      final match = _packageFrame.firstMatch(line);
      if (match == null) continue;
      frames.add({
        'platform': 'custom',
        'lang': 'dart',
        'function': match[1]!,
        'filename': match[2]!,
        'lineno': int.parse(match[3]!),
        'in_app': true,
        'resolved': true,
      });
      if (frames.length == 5) break;
    }
    final origin = framework ? 'flutter_framework' : 'dart_zone';
    final top = frames.firstOrNull;
    final fingerprint = sha256
        .convert(
          utf8.encode(
            jsonEncode([origin, category, top?['filename'], top?['function']]),
          ),
        )
        .toString();
    return PosthogDartError._(fingerprint, {
      'type': category,
      'value': 'ZolNit reported a Dart error',
      'mechanism': {'handled': framework, 'synthetic': true},
      if (frames.isNotEmpty)
        'stacktrace': {'type': 'raw', 'frames': frames.reversed.toList()},
    });
  }

  static final _packageFrame = RegExp(
    r'^#[0-9]+\s+([A-Za-z_][A-Za-z0-9_.]{0,95})\s+\((package:fl_clash/(?:[a-z_]{1,36}/){0,6}[a-z_]{1,50}\.dart):([0-9]{1,6})(?::[0-9]{1,5})?\)$',
  );

  final String fingerprint;
  final Map<String, Object> _exception;

  Map<String, Object> properties() => {
    r'$exception_list': [_exception],
    r'$exception_fingerprint': fingerprint,
  };
}
