import 'dart:ui' as ui;

import 'package:fl_clash/common/posthog_replay.dart';
import 'package:fl_clash/ui/liquid_glass.dart';
import 'package:fl_clash/views/zolnit/replay_frame.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'independent replay layers exclude private paint overlapping an approved box',
    (tester) async {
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
                        child: RepaintBoundary(
                          key: keys[i],
                          child: const SizedBox(
                            width: 18,
                            height: 18,
                            child: ColoredBox(color: safe),
                          ),
                        ),
                      ),
                    const Positioned(
                      left: 14,
                      top: 16,
                      width: 18,
                      height: 18,
                      child: ColoredBox(color: private),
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
          viewport: root,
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
      final actualPixel = await tester.runAsync(() async {
        final whole = await root.toImage(pixelRatio: 0.5);
        try {
          final bytes = (await whole.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!.buffer.asUint8List();
          return bytes.sublist(approved, approved + 4);
        } finally {
          whole.dispose();
        }
      });
      expect(actualPixel, [255, 0, 255, 255]);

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
          viewport: root,
          regionBoxes: boxes,
          active: () => false,
          timestamp: DateTime.utc(2026),
        ),
      );
      expect(revoked, isNull);
      final late = await tester.runAsync(() async {
        var current = true;
        final pending = captureZolnitReplayViewport(
          viewport: root,
          regionBoxes: boxes,
          active: () => current,
          timestamp: DateTime.utc(2026),
        );
        current = false;
        return pending;
      });
      expect(late, isNull);
    },
  );

  testWidgets('recorded controls do not sample the live glass backdrop', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: LiquidGlassScope(
          enabled: true,
          child: ZolnitReplayCanvas(
            access: ZolnitReplayAccess(
              projectToken: 'phc_SyntheticReplay0123456789',
              subject: 'synthetic_replay_subject',
              isCurrent: () => true,
              reserve: () => false,
            ),
            connectVisible: () => true,
            child: Builder(
              builder: (context) {
                expect(LiquidGlassScope.of(context), isTrue);
                return ZolnitReplayCanvas.reveal(
                  context,
                  ZolnitReplayRegion.action,
                  Builder(
                    builder: (context) =>
                        Text(LiquidGlassScope.of(context) ? 'glass' : 'solid'),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('solid'), findsOneWidget);
  });

  testWidgets(
    'idling at Connect does not arm capture and a tap reserves once',
    (tester) async {
      var nativeChecks = 0;
      var reservations = 0;
      const channel = MethodChannel('com.zolmid.zolnit/replay_visibility');
      final binary =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      binary.setMockMethodCallHandler(channel, (call) {
        if (call.method == 'visible') {
          nativeChecks++;
          return Future.value(true);
        }
        return Future.value();
      });
      addTearDown(() => binary.setMockMethodCallHandler(channel, null));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ZolnitReplayCanvas(
            access: ZolnitReplayAccess(
              projectToken: 'phc_SyntheticReplay0123456789',
              subject: 'synthetic_replay_subject',
              isCurrent: () => true,
              reserve: () => ++reservations == 1,
            ),
            connectVisible: () => true,
            child: GestureDetector(
              onTap: ZolnitReplayCanvas.startForConnect,
              child: const Center(child: Text('Connect')),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 12));
      expect(nativeChecks, 0);
      expect(reservations, 0);
      await tester.tap(find.text('Connect'));
      await tester.pump();
      expect(nativeChecks, greaterThan(0));
      expect(reservations, 1);
      await tester.tap(find.text('Connect'));
      await tester.pump();
      expect(reservations, 1);
      ZolnitReplayCanvas.revokeForTransition();
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
