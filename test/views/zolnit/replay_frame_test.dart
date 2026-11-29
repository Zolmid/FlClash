import 'dart:ui' as ui;

import 'package:fl_clash/views/zolnit/replay_frame.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('replay only copies measured approved render boxes', (
    tester,
  ) async {
    const safe = Color(0xFF00FF00);
    const private = Color(0xFFFF00FF);
    final boundary = GlobalKey();
    final keys = List.generate(3, (_) => GlobalKey());

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox(
              width: 120,
              height: 80,
              child: Stack(
                children: [
                  const Positioned.fill(child: ColoredBox(color: private)),
                  for (var i = 0; i < keys.length; i++)
                    Positioned(
                      left: 14.0 + 28 * i,
                      top: 16,
                      child: SizedBox(
                        key: keys[i],
                        width: 18,
                        height: 18,
                        child: const ColoredBox(color: safe),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final root =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    List<RenderObject?> boxes() => [
      for (final key in keys) key.currentContext?.findRenderObject(),
    ];
    final result = await tester.runAsync(
      () => captureZolnitReplayViewport(
        boundary: root,
        regionBoxes: boxes,
        active: () => true,
        timestamp: DateTime.utc(2026),
      ),
    );
    expect(result, isNotNull);
    final frame = result!;
    final rgba = (await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(frame.png);
      final decoded = (await codec.getNextFrame()).image;
      try {
        final data = await decoded.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        return data!.buffer.asUint8List();
      } finally {
        decoded.dispose();
        codec.dispose();
      }
    }))!;
    final approved = (10 * frame.width + 9) * 4;
    expect(rgba.sublist(approved, approved + 4), [0, 255, 0, 255]);
    expect(rgba.sublist(0, 4), [0, 0, 0, 255]);
    expect(
      Iterable<int>.generate(
        rgba.length ~/ 4,
      ).any((i) => rgba[4 * i] > 180 && rgba[4 * i + 2] > 180),
      isFalse,
    );

    final revoked = await tester.runAsync(
      () => captureZolnitReplayViewport(
        boundary: root,
        regionBoxes: boxes,
        active: () => false,
        timestamp: DateTime.utc(2026),
      ),
    );
    expect(revoked, isNull);
    final late = await tester.runAsync(() async {
      var current = true;
      final pending = captureZolnitReplayViewport(
        boundary: root,
        regionBoxes: boxes,
        active: () => current,
        timestamp: DateTime.utc(2026),
      );
      current = false;
      return pending;
    });
    expect(late, isNull);
  });
}
