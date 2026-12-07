import 'dart:math' as math;

import 'package:fl_clash/views/zolnit/backdrop_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the lights take different paths and stay entirely in bounds', () {
    final first = ZolnitBackdropMotion(random: math.Random(42));
    final second = ZolnitBackdropMotion(random: math.Random(7));
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    final starts = List.generate(3, first.center);
    final longestDrift = List.filled(3, 0.0);
    for (var frame = 0; frame < 1200; frame++) {
      first.step(.032);
      second.step(.032);
      for (var index = 0; index < starts.length; index++) {
        final center = first.center(index);
        const radiusX = ZolnitBackdropMotion.radiusX;
        const radiusY = ZolnitBackdropMotion.radiusY;
        expect(center.dx, inInclusiveRange(radiusX, 1 - radiusX));
        expect(center.dy, inInclusiveRange(radiusY, 1 - radiusY));
        longestDrift[index] = math.max(
          longestDrift[index],
          (center - starts[index]).distance,
        );
      }
    }
    expect(longestDrift, everyElement(greaterThan(.12)));
    expect(
      List.generate(3, first.center),
      isNot(List.generate(3, second.center)),
    );
  });

  test('nearby lights repel more strongly with equal and opposite forces', () {
    final close = ZolnitBackdropMotion.repulsion(const Offset(.12, 0));
    final far = ZolnitBackdropMotion.repulsion(const Offset(.36, 0));
    expect(close.dx, greaterThan(far.dx));
    expect(far.dx, greaterThan(0));
    expect(ZolnitBackdropMotion.repulsion(const Offset(-.12, 0)), -close);
    expect(ZolnitBackdropMotion.repulsion(const Offset(.8, 0)), Offset.zero);
    expect(ZolnitBackdropMotion.repulsion(Offset.zero).dx.isFinite, isTrue);
  });
}
