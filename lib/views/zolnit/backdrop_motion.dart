import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

class ZolnitBackdropMotion extends ChangeNotifier {
  ZolnitBackdropMotion({math.Random? random})
    : _random = random ?? math.Random() {
    _lights = [
      for (final center in const [
        Offset(.35, .33),
        Offset(.65, .40),
        Offset(.57, .68),
      ])
        _BackdropLight(center, _random.nextDouble() * 2 * math.pi),
    ];
  }

  static const radiusX = .34;
  static const radiusY = .31;

  final math.Random _random;
  late final List<_BackdropLight> _lights;

  Offset center(int index) => _lights[index].center;

  void step(double seconds) {
    final forces = List.filled(_lights.length, Offset.zero);
    for (var i = 0; i < _lights.length; i++) {
      for (var j = i + 1; j < _lights.length; j++) {
        final force = repulsion(_lights[i].center - _lights[j].center);
        forces[i] += force;
        forces[j] -= force;
      }
    }
    for (var i = 0; i < _lights.length; i++) {
      _lights[i].advance(seconds, forces[i], _random);
    }
    notifyListeners();
  }

  @visibleForTesting
  static Offset repulsion(Offset separation) {
    const range = .47;
    final distance = separation.distance;
    if (distance >= range) return Offset.zero;
    final direction = distance == 0
        ? const Offset(1, 0)
        : separation / distance;
    final proximity = 1 - distance / range;
    return direction * (.68 * proximity * proximity);
  }
}

class _BackdropLight {
  _BackdropLight(this.center, this._heading)
    : _velocity = Offset.fromDirection(_heading, .12);

  Offset center;
  Offset _velocity;
  double _heading;
  double _turnIn = 0;

  void advance(double seconds, Offset force, math.Random random) {
    _turnIn -= seconds;
    if (_turnIn <= 0) {
      _heading += (random.nextDouble() - .5) * math.pi * .8;
      _turnIn = 1.2 + random.nextDouble() * 2;
    }

    final desiredVelocity = Offset.fromDirection(_heading, .13);
    _velocity += ((desiredVelocity - _velocity) * 2 + force) * seconds;
    final next = center + _velocity * seconds;
    final inside = Offset(
      next.dx.clamp(
        ZolnitBackdropMotion.radiusX,
        1 - ZolnitBackdropMotion.radiusX,
      ),
      next.dy.clamp(
        ZolnitBackdropMotion.radiusY,
        1 - ZolnitBackdropMotion.radiusY,
      ),
    );
    final hitX = next.dx != inside.dx;
    final hitY = next.dy != inside.dy;
    if (hitX || hitY) {
      final heading = Offset.fromDirection(_heading);
      _heading = Offset(
        hitX ? -heading.dx : heading.dx,
        hitY ? -heading.dy : heading.dy,
      ).direction;
      _velocity = Offset(
        hitX ? -_velocity.dx * .65 : _velocity.dx,
        hitY ? -_velocity.dy * .65 : _velocity.dy,
      );
    }
    center = inside;
  }
}
