import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fl_clash/common/posthog_replay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _Transport extends http.BaseClient {
  _Transport(this.sendRequest);

  final Future<http.StreamedResponse> Function(http.BaseRequest) sendRequest;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      sendRequest(request);

  @override
  void close() => closed = true;
}

ZolnitReplayAccess _access(bool Function() current) => ZolnitReplayAccess(
  projectToken: 'phc_SyntheticReplay0123456789',
  subject: 'synthetic_replay_subject',
  isCurrent: current,
  reserve: current,
);

ZolnitReplayFrame _frame(int seconds, {int width = 48, int length = 24}) =>
    ZolnitReplayFrame(
      png: Uint8List.fromList(List.filled(length, 17)),
      width: width,
      height: 48,
      timestamp: DateTime.utc(2026).add(Duration(seconds: seconds)),
    );

void main() {
  test('revoked or invisible sessions never open a socket', () async {
    var current = true;
    final batch = ZolnitReplayBatch(
      access: _access(() => current),
      clientFactory: () => fail('created a transport in a closed scope'),
    );
    final frame = _frame(0);
    expect(batch.add(frame), isTrue);
    expect(batch.add(_frame(6)), isTrue);
    final visible = Completer<bool>();
    final delivery = batch.deliver(visible: () => visible.future);
    current = false;
    batch.cancel();
    visible.complete(true);
    expect(await delivery, isFalse);
    expect(frame.png.every((byte) => byte == 0), isTrue);
  });

  test(
    'delivery uses only bounded mobile snapshots and aborts an old request',
    () async {
      final sent = Completer<http.AbortableRequest>();
      final response = Completer<http.StreamedResponse>();
      final transport = _Transport((request) {
        sent.complete(request as http.AbortableRequest);
        return response.future;
      });
      final batch = ZolnitReplayBatch(
        access: _access(() => true),
        clientFactory: () => transport,
      );
      expect(batch.add(_frame(0)), isTrue);
      expect(batch.add(_frame(2, width: 49)), isFalse);
      expect(
        batch.add(_frame(4, length: ZolnitReplayBatch.maxFrameBytes + 1)),
        isFalse,
      );
      expect(batch.add(_frame(7)), isTrue);
      final delivered = batch.deliver(visible: () async => true);
      final request = await sent.future;
      expect(request.url, Uri.https('relay.zolmid.com', '/s/'));
      expect(request.method, 'POST');
      expect(request.followRedirects, isFalse);
      expect(
        request.bodyBytes.length,
        lessThan(ZolnitReplayBatch.maxBodyBytes),
      );
      final rows = jsonDecode(request.body) as List;
      expect(rows, hasLength(3));
      expect(rows.map((row) => row['event']).toSet(), {r'$snapshot'});
      expect(rows.map((row) => row['distinct_id']).toSet(), {
        'synthetic_replay_subject',
      });
      final properties = rows.map((row) => row['properties'] as Map).toList();
      expect(
        properties.map((props) => props[r'$session_id']).toSet(),
        hasLength(1),
      );
      expect(
        properties.every((props) => props[r'$geoip_disable'] == true),
        isTrue,
      );
      expect(properties.map((props) => props[r'$snapshot_data'][0]['type']), [
        4,
        2,
        2,
      ]);
      final abort = request.abortTrigger!;
      batch.cancel();
      await abort;
      expect(transport.closed, isTrue);
      response.complete(http.StreamedResponse(const Stream.empty(), 200));
      expect(await delivered, isFalse);
    },
  );

  test('short or oversized capture cannot be submitted', () async {
    final batch = ZolnitReplayBatch(
      access: _access(() => true),
      clientFactory: () => fail('short capture opened a transport'),
    );
    for (var i = 0; i < ZolnitReplayBatch.maxFrames; i++) {
      expect(batch.add(_frame(i ~/ 2, length: 1)), i.isEven);
    }
    expect(await batch.deliver(visible: () async => true), isFalse);
  });
}
