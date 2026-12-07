import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'posthog_error.dart';
import 'posthog_network_context.dart';
import 'zolnit_survey.dart';

typedef _QueuedEvent = ({Map<String, Object> data, Completer<void> finished});

const zolnitPosthogRelayHost = 'relay.zolmid.com';

class ZolnitPosthogSdk {
  ZolnitPosthogSdk() : _clientFactory = http.Client.new;

  @visibleForTesting
  ZolnitPosthogSdk.testing(this._clientFactory);

  final http.Client Function() _clientFactory;
  static final _captureUri = Uri.https(
    zolnitPosthogRelayHost,
    '/i/v1/analytics/events',
  );
  static final _flagsUri = Uri.https(zolnitPosthogRelayHost, '/flags', {
    'v': '2',
  });
  static const _timeout = Duration(seconds: 5);
  http.Client? _client;
  String? _token;
  String? _subject;
  int _generation = 0;
  static const _maxCaptureEvents = 64;
  static const _maxCaptureBatch = 8;
  final _pendingCapture = Queue<_QueuedEvent>();
  final _requests = <Completer<void>>{};
  List<_QueuedEvent>? _captureInFlight;
  bool _captureScheduled = false;

  static bool validProjectToken(String token) =>
      RegExp(r'^phc_[A-Za-z0-9]{16,128}$').hasMatch(token);

  Future<void> start({
    required String projectToken,
    required String subject,
  }) async {
    _clear();
    if (!validProjectToken(projectToken) ||
        !RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(subject)) {
      return;
    }
    _token = projectToken;
    _subject = subject;
    _client = _clientFactory();
  }

  Future<void> stop() async {
    _clear();
  }

  void _clear() {
    _generation++;
    final client = _client;
    _client = null;
    _token = null;
    _subject = null;
    _captureScheduled = false;
    final entries = [..._pendingCapture, ...?_captureInFlight];
    _pendingCapture.clear();
    _captureInFlight = null;
    for (final abort in _requests) {
      if (!abort.isCompleted) abort.complete();
    }
    _requests.clear();
    client?.close();
    for (final entry in entries) {
      entry.finished.complete();
    }
  }

  Future<void> capture(String event, Map<String, Object> properties) async {
    final safe = _approved(event, properties);
    final subject = _subject;
    final queued = _pendingCapture.length + (_captureInFlight?.length ?? 0);
    if (safe == null || subject == null || queued >= _maxCaptureEvents) return;
    final time = DateTime.now().toUtc();
    final finished = Completer<void>();
    _pendingCapture.add((
      data: {
        'event': event,
        'uuid': newPosthogUuid(time),
        'timestamp': time.toIso8601String(),
        'distinct_id': subject,
        'properties': safe,
      },
      finished: finished,
    ));
    _scheduleCaptureBatch();
    return finished.future;
  }

  void _scheduleCaptureBatch() {
    if (_captureScheduled ||
        _captureInFlight != null ||
        _pendingCapture.isEmpty) {
      return;
    }
    _captureScheduled = true;
    final generation = _generation;
    scheduleMicrotask(() => unawaited(_drainCaptureBatch(generation)));
  }

  Future<void> _drainCaptureBatch(int generation) async {
    if (generation != _generation) return;
    _captureScheduled = false;
    final token = _token;
    if (token == null || _pendingCapture.isEmpty) return;
    final batch = [
      for (
        var index = 0;
        index < _maxCaptureBatch && _pendingCapture.isNotEmpty;
        index++
      )
        _pendingCapture.removeFirst(),
    ];
    _captureInFlight = batch;
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      await _send(
        _captureUri,
        {
          'created_at': now,
          'batch': [for (final entry in batch) entry.data],
        },
        {
          'authorization': 'Bearer $token',
          'posthog-sdk-info': 'zolnit-app/1.0.0',
          'posthog-request-id': newPosthogUuid(),
          'posthog-attempt': '1',
          'posthog-request-timestamp': now,
        },
      );
    } finally {
      if (identical(_captureInFlight, batch)) {
        _captureInFlight = null;
        for (final entry in batch) {
          entry.finished.complete();
        }
        _scheduleCaptureBatch();
      }
    }
  }

  Future<bool> helpShortcuts() async {
    final token = _token;
    final subject = _subject;
    final generation = _generation;
    if (token == null || subject == null) return false;
    final body = await _send(_flagsUri, {
      'api_key': token,
      'distinct_id': subject,
    }, {});
    if (generation != _generation || body == null) return false;
    try {
      final data = jsonDecode(body);
      if (data is! Map ||
          data['errorsWhileComputingFlags'] == true ||
          data['quotaLimited'] != null ||
          data['quota_limited'] != null) {
        return false;
      }
      final flags = data['flags'];
      final flag = flags is Map ? flags['help_shortcuts_v2'] : null;
      return flag is Map && flag['enabled'] == true && flag['variant'] == null;
    } catch (_) {
      return false;
    }
  }

  Future<ZolnitSurvey?> survey(String moment) async {
    final token = _token;
    final generation = _generation;
    if (token == null) return null;
    final body = await _send(
      Uri.https(zolnitPosthogRelayHost, '/api/surveys', {'token': token}),
      null,
      {},
    );
    if (body == null || generation != _generation) return null;
    try {
      return ZolnitSurvey.parse(body, moment, DateTime.now());
    } on FormatException {
      return null;
    }
  }

  Future<bool> recordSurvey(
    ZolnitSurvey survey, {
    required String platform,
    required String event,
    required String eventId,
    String? answer,
  }) async {
    final token = _token;
    final subject = _subject;
    final generation = _generation;
    if (token == null ||
        subject == null ||
        !const {
          'android',
          'ios',
          'macos',
          'windows',
          'linux',
        }.contains(platform) ||
        !const {
          'survey shown',
          'survey sent',
          'survey dismissed',
        }.contains(event) ||
        (event == 'survey sent'
            ? !survey.choices.contains(answer)
            : answer != null)) {
      return false;
    }
    final result = await _send(Uri.https(zolnitPosthogRelayHost, '/i/v0/e/'), {
      'api_key': token,
      'event': event,
      'uuid': eventId,
      'properties': {
        'distinct_id': subject,
        'surface': 'app',
        'platform': platform,
        'schema_version': 1,
        'survey_moment': survey.moment,
        r'$geoip_disable': true,
        r'$process_person_profile': false,
        r'$survey_id': survey.id,
        r'$survey_iteration': ?survey.iteration,
        if (answer != null) ...{
          r'$survey_completed': true,
          r'$survey_submission_id': eventId,
          '\$survey_response_${survey.questionId}': answer,
        },
      },
    }, {});
    return generation == _generation && result != null;
  }

  Future<String?> _send(
    Uri uri,
    Object? body,
    Map<String, String> headers,
  ) async {
    final client = _client;
    if (client == null) return null;
    final abort = Completer<void>();
    _requests.add(abort);
    final deadline = Timer(_timeout, () {
      if (!abort.isCompleted) abort.complete();
    });
    try {
      final request =
          http.AbortableRequest(
              body == null ? 'GET' : 'POST',
              uri,
              abortTrigger: abort.future,
            )
            ..followRedirects = false
            ..headers.addAll({
              if (body != null) 'content-type': 'application/json',
              'user-agent': 'zolnit-app/1.0.0',
              ...headers,
            });
      if (body != null) request.body = jsonEncode(body);
      final response = await client.send(request).timeout(_timeout);
      if (response.statusCode != 200) return null;
      return await _readResponse(response.stream).timeout(_timeout);
    } catch (_) {
      return null;
    } finally {
      deadline.cancel();
      if (!abort.isCompleted) abort.complete();
      _requests.remove(abort);
    }
  }
}

Future<String?> _readResponse(Stream<List<int>> stream) async {
  final bytes = <int>[];
  await for (final chunk in stream) {
    if (bytes.length + chunk.length > 65536) return null;
    bytes.addAll(chunk);
  }
  return utf8.decode(bytes);
}

String newPosthogUuid([DateTime? eventTime]) {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  if (eventTime != null) {
    final millis = eventTime.millisecondsSinceEpoch;
    for (var index = 0; index < 6; index++) {
      bytes[index] = (millis >> (8 * (5 - index))) & 0xff;
    }
  }
  bytes[6] = (bytes[6] & 0x0f) | (eventTime == null ? 0x40 : 0x70);
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

Map<String, Object>? _approved(String event, Map<String, Object> input) {
  const events = {
    'auth_signed_in',
    'plan_viewed',
    'checkout_started',
    'app_screen_viewed',
    'app_opened',
    'app_feature_used',
    'vpn_connect_attempted',
    'vpn_connect_result',
    'vpn_quality_sampled',
    'node_latency_batch_completed',
    'vpn_connected_interval',
    'help_opened',
    r'$exception',
  };
  if (!events.contains(event)) return null;
  final out = <String, Object>{r'$geoip_disable': true};
  void choice(String key, Set<Object> values) {
    final value = input[key];
    if (values.contains(value)) out[key] = value!;
  }

  if (input['schema_version'] is! int ||
      input['schema_version'] != 1 ||
      input['surface'] != 'app' ||
      !const {
        'android',
        'ios',
        'macos',
        'windows',
        'linux',
      }.contains(input['platform'])) {
    return null;
  }
  out['schema_version'] = 1;
  out['surface'] = 'app';
  out['platform'] = input['platform']!;
  final version = input['app_version'];
  if (version is String &&
      RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$').hasMatch(version)) {
    out['app_version'] = version;
  }
  final build = input['app_build'];
  if (build is String && RegExp(r'^[0-9]{1,16}$').hasMatch(build)) {
    out['app_build'] = build;
  }
  switch (event) {
    case 'app_opened':
      choice('entry', {'initial', 'foreground_return'});
      if (!out.containsKey('entry')) return null;
    case 'app_feature_used':
      choice('feature', {'routing_rule', 'routing_global', 'latency_test'});
      if (!out.containsKey('feature')) return null;
    case 'vpn_connected_interval':
      final seconds = input['observed_seconds'];
      if (seconds is! int || seconds < 1 || seconds > 86400) return null;
      choice('interval_end', {'checkpoint', 'disconnected', 'background'});
      if (!out.containsKey('interval_end')) return null;
      out['observed_seconds'] = seconds;
    case 'node_latency_batch_completed':
      final metrics = _approvedNodeLatency(input);
      if (metrics == null) return null;
      out.addAll(metrics);
    case r'$exception':
      final error = input['dart_error'];
      if (error is! PosthogDartError || !out.containsKey('app_version')) {
        return null;
      }
      out.addAll(error.properties());
  }
  if (const {
    'app_screen_viewed',
    'plan_viewed',
    'help_opened',
  }.contains(event)) {
    choice('route_name', {
      'connect',
      'nodes',
      'plans',
      'account',
      'support_entry',
    });
    if (!out.containsKey('route_name')) return null;
  }
  if (event == 'checkout_started') {
    choice('billing_period', {
      'month_price',
      'quarter_price',
      'half_year_price',
      'year_price',
      'two_year_price',
      'three_year_price',
      'onetime_price',
      'monthly',
      'quarterly',
      'half_yearly',
      'yearly',
      'one_time',
    });
    if (!out.containsKey('billing_period')) return null;
  }
  if (event == 'vpn_connect_result' || event == 'vpn_quality_sampled') {
    choice('result', {
      'success',
      'failed',
      'denied',
      'timeout',
      'unknown',
      'failure',
      'cancelled',
    });
    if (!out.containsKey('result')) return null;
  }
  if (event == 'vpn_connect_result') {
    choice('elapsed_ms_bucket', {
      'lt_1000',
      '1000_4999',
      '5000_14999',
      'gte_15000',
    });
    choice('reason_code', {
      'permission',
      'configuration',
      'rejected',
      'not_connected',
      'timeout',
      'superseded',
      'platform_failure',
    });
  }
  if (event == 'vpn_quality_sampled') {
    final latency = input['latency_ms'];
    if (latency is int && latency >= 0 && latency <= 120000) {
      out['latency_ms'] = latency;
    }
    final version = input['os_version'];
    if (version is String &&
        RegExp(r'^[1-9][0-9]?(?:\.[0-9]{1,2})?$').hasMatch(version)) {
      out['os_version'] = version;
    }
    choice('device_type', {'mobile', 'tablet', 'desktop', 'tv'});
    out.addAll(posthogNetworkFields(input));
  }
  return out;
}

Map<String, Object>? _approvedNodeLatency(Map<String, Object> input) {
  if (input['measurement'] != 'core_proxy_url_test') return null;
  const fields = [
    'target_count',
    'succeeded',
    'timed_out',
    'failed',
    'unobserved',
    'latency_lt_100_ms',
    'latency_100_299_ms',
    'latency_300_999_ms',
    'latency_ge_1000_ms',
  ];
  final counts = <String, int>{};
  for (final field in fields) {
    final value = input[field];
    if (value is! int || value < 0 || value > 4096) return null;
    counts[field] = value;
  }
  final succeeded = counts['succeeded']!;
  final measured = succeeded + counts['timed_out']! + counts['failed']!;
  final bucketCount =
      counts['latency_lt_100_ms']! +
      counts['latency_100_299_ms']! +
      counts['latency_300_999_ms']! +
      counts['latency_ge_1000_ms']!;
  if (measured == 0 ||
      measured + counts['unobserved']! != counts['target_count'] ||
      bucketCount != succeeded) {
    return null;
  }
  return {'measurement': 'core_proxy_url_test', ...counts};
}
