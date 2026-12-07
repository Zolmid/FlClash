import 'dart:async';

typedef VpnTelemetryCapture =
    void Function(
      String event,
      Map<String, Object> fields, {
      required int generation,
      bool diagnostic,
    });

class PosthogVpnAttempt {
  PosthogVpnAttempt({
    required this.capture,
    required this.analyticsGeneration,
    required this.diagnosticGeneration,
    required this.current,
    required this.confirmed,
    this.timeout = const Duration(seconds: 30),
    this.pollInterval = const Duration(milliseconds: 250),
  }) {
    _clock.start();
    _emit('vpn_connect_attempted', const {}, analyticsGeneration);
    _timer = Timer.periodic(pollInterval, (_) => _poll());
    _deadline = Timer(timeout, () => _finish('timeout', 'timeout'));
  }

  final VpnTelemetryCapture capture;
  final int? analyticsGeneration;
  final int? diagnosticGeneration;
  final bool Function() current;
  final bool Function() confirmed;
  final Duration timeout;
  final Duration pollInterval;
  final Stopwatch _clock = Stopwatch();
  Timer? _timer;
  Timer? _deadline;
  bool _accepted = false;
  Map<String, Object>? networkContext;
  bool _finished = false;

  void completed(bool accepted, {String failureReason = 'platform_failure'}) {
    if (_finished) return;
    if (!accepted) {
      _finish('failure', failureReason);
      return;
    }
    _accepted = true;
    _poll();
  }

  void cancel() {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    _deadline?.cancel();
    _clock.stop();
  }

  void _poll() {
    if (!current()) {
      cancel();
    } else if (_accepted && confirmed()) {
      _finish('success', null);
    }
  }

  void _finish(String result, String? reason) {
    if (_finished) return;
    if (!current()) {
      cancel();
      return;
    }
    final elapsed = _clock.elapsedMilliseconds;
    cancel();
    _emit('vpn_connect_result', {
      'result': result,
      'reason_code': ?reason,
      'elapsed_ms_bucket': elapsed < 1000
          ? 'lt_1000'
          : elapsed < 5000
          ? '1000_4999'
          : elapsed < 15000
          ? '5000_14999'
          : 'gte_15000',
    }, analyticsGeneration);
    if (_accepted) {
      _emit(
        'vpn_quality_sampled',
        {...?networkContext, 'result': result},
        diagnosticGeneration,
        diagnostic: true,
      );
    }
  }

  void _emit(
    String event,
    Map<String, Object> fields,
    int? generation, {
    bool diagnostic = false,
  }) {
    if (generation == null) return;
    try {
      capture(event, fields, generation: generation, diagnostic: diagnostic);
    } catch (_) {
      // Telemetry must not affect the connection action.
    }
  }
}
