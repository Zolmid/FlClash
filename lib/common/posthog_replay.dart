import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'posthog_sdk.dart' show newPosthogUuid, zolnitPosthogRelayHost;

final class ZolnitReplayAccess {
  const ZolnitReplayAccess({
    required this.projectToken,
    required this.subject,
    required this.isCurrent,
    required this.reserve,
  });

  final String projectToken;
  final String subject;
  final bool Function() isCurrent;
  final bool Function() reserve;
}

final class ZolnitReplayFrame {
  const ZolnitReplayFrame({
    required this.png,
    required this.width,
    required this.height,
    required this.timestamp,
  });

  final Uint8List png;
  final int width;
  final int height;
  final DateTime timestamp;
}

final class ZolnitReplayBatch {
  ZolnitReplayBatch({
    required this.access,
    http.Client Function()? clientFactory,
  }) : _clientFactory = clientFactory ?? http.Client.new;

  static const maxFrames = 8;
  static const maxFrameBytes = 96 * 1024;
  static const maxBodyBytes = 512 * 1024;
  static const _minimumSpan = Duration(seconds: 5);
  static final _ingestion = Uri.https(zolnitPosthogRelayHost, '/s/');

  final ZolnitReplayAccess access;
  final http.Client Function() _clientFactory;
  final _frames = <ZolnitReplayFrame>[];
  final _abort = Completer<void>();
  late final _id = newPosthogUuid();
  int _imageBytes = 0;
  bool _sending = false;
  http.Client? _client;

  bool get active => !_abort.isCompleted && access.isCurrent();
  bool get full => _frames.length == maxFrames;

  bool add(ZolnitReplayFrame frame) {
    if (!active ||
        _sending ||
        full ||
        frame.png.isEmpty ||
        frame.png.length > maxFrameBytes ||
        frame.width <= 0 ||
        frame.height <= 0 ||
        frame.width > 512 ||
        frame.height > 512 ||
        _imageBytes + frame.png.length > maxBodyBytes ~/ 2) {
      return false;
    }
    if (_frames.isNotEmpty &&
        (!frame.timestamp.isAfter(_frames.last.timestamp) ||
            frame.width != _frames.first.width ||
            frame.height != _frames.first.height)) {
      return false;
    }
    _frames.add(frame);
    _imageBytes += frame.png.length;
    return true;
  }

  Future<bool> deliver({required Future<bool> Function() visible}) async {
    if (!active ||
        _sending ||
        _frames.length < 2 ||
        _frames.last.timestamp.difference(_frames.first.timestamp) <
            _minimumSpan) {
      cancel();
      return false;
    }
    _sending = true;
    Uint8List? encoded;
    try {
      if (!await visible().timeout(const Duration(seconds: 1)) || !active) {
        return false;
      }
      final body = encoded = utf8.encode(jsonEncode(_envelopes()));
      _clear();
      if (body.length > maxBodyBytes ||
          !active ||
          !await visible().timeout(const Duration(seconds: 1)) ||
          !active) {
        return false;
      }
      final client = _client = _clientFactory();
      final request =
          http.AbortableRequest('POST', _ingestion, abortTrigger: _abort.future)
            ..followRedirects = false
            ..headers['Content-Type'] = 'application/json'
            ..bodyBytes = body;
      return await client
          .send(request)
          .timeout(const Duration(seconds: 6))
          .then((reply) async {
            await reply.stream
                .listen(null)
                .cancel()
                .timeout(const Duration(seconds: 1));
            return active && reply.statusCode >= 200 && reply.statusCode < 300;
          });
    } catch (_) {
      return false;
    } finally {
      cancel();
      encoded?.fillRange(0, encoded.length, 0);
    }
  }

  void cancel() {
    if (!_abort.isCompleted) _abort.complete();
    _client?.close();
    _client = null;
    _clear();
  }

  void _clear() {
    for (final frame in _frames) {
      frame.png.fillRange(0, frame.png.length, 0);
    }
    _frames.clear();
    _imageBytes = 0;
  }

  List<Map<String, Object>> _envelopes() {
    final first = _frames.first;
    return [
      _event(first.timestamp, 4, {
        'href': 'zolnit://connect',
        'width': first.width,
        'height': first.height,
      }),
      for (final frame in _frames)
        _event(frame.timestamp, 2, {
          'wireframes': [
            {
              'type': 'screenshot',
              'id': 1,
              'x': 0,
              'y': 0,
              'width': frame.width,
              'height': frame.height,
              'base64': 'data:image/png;base64,${base64Encode(frame.png)}',
            },
          ],
          'initialOffset': {'top': 0, 'left': 0},
        }),
    ];
  }

  Map<String, Object> _event(
    DateTime at,
    int type,
    Map<String, Object> data,
  ) => {
    'api_key': access.projectToken,
    'event': r'$snapshot',
    'distinct_id': access.subject,
    'timestamp': at.toUtc().toIso8601String(),
    'properties': {
      r'$snapshot_source': 'mobile',
      r'$session_id': _id,
      r'$window_id': _id,
      r'$geoip_disable': true,
      r'$snapshot_data': [
        {'type': type, 'timestamp': at.millisecondsSinceEpoch, 'data': data},
      ],
    },
  };
}
