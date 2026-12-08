import 'package:fl_clash/ui/context.dart';
import 'package:fl_clash/ui/liquid_glass.dart';
import 'package:fl_clash/ui/motion.dart';
import 'package:fl_clash/ui/shape.dart';
import 'package:fl_clash/ui/surface.dart';
import 'package:fl_clash/ui/typography.dart';
import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  static const double _height = 44;
  static const double _inset = 4;

  final List<(T, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final count = segments.length;
    final index = segments.indexWhere((segment) => segment.$1 == value);
    return Container(
      height: _height,
      padding: const EdgeInsets.all(_inset),
      decoration: ShapeDecoration(
        color: context.raisedSurfaceLevel.colorOf(colorScheme),
        shape: AppShape.full,
      ),
      child: Stack(
        children: [
          if (index >= 0)
            AnimatedAlign(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: AlignmentDirectional(
                count == 1 ? 0 : index * 2 / (count - 1) - 1,
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: colorScheme.primary,
                    shape: AppShape.full,
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final (option, label) in segments)
                Expanded(
                  child: Semantics(
                    selected: option == value,
                    button: true,
                    child: FocusRing(
                      shape: AppShape.full,
                      standsOff: option == value,
                      child: Material(
                        type: MaterialType.transparency,
                        shape: AppShape.full,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: AppShape.full,
                          mouseCursor: option == value
                              ? SystemMouseCursors.basic
                              : null,
                          splashFactory: option == value
                              ? NoSplash.splashFactory
                              : null,
                          // A null onTap would unfocus the selected segment.
                          onTap: option == value
                              ? () {}
                              : () => onChanged(option),
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: AppTextStyle.subheadline
                                  .of(context, emphasized: option == value)
                                  .copyWith(
                                    color: option == value
                                        ? colorScheme.onPrimary
                                        : colorScheme.onSurfaceVariant,
                                  ),
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class GlassSegmentedControl<T> extends StatefulWidget {
  const GlassSegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    required this.trackColor,
    required this.selectionColor,
    required this.foregroundColor,
    required this.disabledColor,
    required this.borderColor,
    this.disabledValues = const {},
  });

  final List<(T, String)> segments;
  final T? value;
  final ValueChanged<T>? onChanged;
  final Color trackColor;
  final Color selectionColor;
  final Color foregroundColor;
  final Color disabledColor;
  final Color borderColor;
  final Set<T> disabledValues;

  @override
  State<GlassSegmentedControl<T>> createState() =>
      _GlassSegmentedControlState<T>();
}

class _GlassSegmentedControlState<T> extends State<GlassSegmentedControl<T>>
    with TickerProviderStateMixin {
  static const double _inset = 3;
  static const double _liftGrowth = 6;
  late final _position = MotionSpring(this, _selectedPosition);
  late final _lift = MotionSpring(this, 0);
  late final _motion = Listenable.merge([_position, _lift]);
  bool _animate = true;
  bool _pressed = false;
  int? _draggedIndex;

  int get _selectedIndex =>
      widget.segments.indexWhere((segment) => segment.$1 == widget.value);

  double get _selectedPosition =>
      _selectedIndex.clamp(0, widget.segments.length).toDouble();

  bool _enabled(int index) =>
      widget.onChanged != null &&
      !widget.disabledValues.contains(widget.segments[index].$1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = !MediaQuery.disableAnimationsOf(context);
    if (!_animate) {
      _position.jumpTo(_selectedPosition);
      _lift.jumpTo(0);
    }
  }

  @override
  void didUpdateWidget(covariant GlassSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null && _pressed) _cancel();
    if (!_pressed &&
        (widget.value != oldWidget.value ||
            widget.segments.length != oldWidget.segments.length)) {
      _settlePosition();
    }
  }

  @override
  void dispose() {
    _position.dispose();
    _lift.dispose();
    super.dispose();
  }

  double _positionAt(Offset point, double width) {
    final count = widget.segments.length;
    final x = Directionality.of(context) == TextDirection.rtl
        ? width - point.dx
        : point.dx;
    return (x * count / width - .5).clamp(0, count - 1).toDouble();
  }

  void _down(Offset point, double width) {
    final index = _positionAt(point, width).round();
    _pressed = _enabled(index);
    _draggedIndex = null;
    if (_pressed && _animate) {
      _position.springTo(index.toDouble(), controlTravelSpring);
      _lift.springTo(1, controlLiftSpring);
    }
  }

  void _drag(Offset point, double width) {
    if (!_pressed) return;
    final position = _positionAt(point, width);
    _draggedIndex = position.round();
    if (_animate) _position.springTo(position, controlFollowSpring);
  }

  void _choose(int index) {
    if (_enabled(index) && index != _selectedIndex) {
      widget.onChanged!(widget.segments[index].$1);
    }
  }

  void _endDrag() {
    final index = _draggedIndex;
    _cancel();
    if (index != null) _choose(index);
  }

  void _settlePosition() {
    if (_animate) {
      _position.springTo(_selectedPosition, controlTravelSpring);
    } else {
      _position.jumpTo(_selectedPosition);
    }
  }

  void _cancel() {
    if (!_pressed) return;
    _pressed = false;
    _draggedIndex = null;
    _settlePosition();
    if (_animate) _lift.springTo(0, controlLiftSpring);
  }

  Widget _lens(BuildContext context, double width) {
    return AnimatedBuilder(
      animation: _motion,
      builder: (context, _) {
        final lift = _lift.value.clamp(0.0, 1.0);
        if (_selectedIndex < 0 && lift == 0) return const SizedBox.shrink();
        final growth = _liftGrowth * lift;
        final pitch = width / widget.segments.length;
        const shape = AppShape.full;
        final glass = lift > 0 && LiquidGlassScope.of(context);
        return PositionedDirectional(
          start: _position.value * pitch - growth / 2,
          top: -growth / 2,
          bottom: -growth / 2,
          width: pitch + growth,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: widget.selectionColor.withValues(
                  alpha: widget.selectionColor.a * (glass ? 1 - .55 * lift : 1),
                ),
                shape: shape,
              ),
              child: glass
                  ? LiquidGlass(
                      style: LiquidGlassStyle.lens(
                        context.colorScheme,
                      ).scale(.68 * lift),
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.segments.length;
    if (count == 0) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: widget.trackColor,
        shape: AppShape.full.copyWith(
          side: BorderSide(color: widget.borderColor),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: LayoutBuilder(
          builder: (context, constraints) => Listener(
            // An accepted horizontal drag reports onEnd even on pointer cancel.
            onPointerCancel: (_) => _cancel(),
            child: GestureDetector(
              supportedDevices: const {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.stylus,
                PointerDeviceKind.invertedStylus,
              },
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragDown: widget.onChanged == null
                  ? null
                  : (details) =>
                        _down(details.localPosition, constraints.maxWidth),
              onHorizontalDragUpdate: widget.onChanged == null
                  ? null
                  : (details) =>
                        _drag(details.localPosition, constraints.maxWidth),
              onHorizontalDragEnd: widget.onChanged == null
                  ? null
                  : (_) => _endDrag(),
              onHorizontalDragCancel: widget.onChanged == null ? null : _cancel,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _lens(context, constraints.maxWidth),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var index = 0; index < count; index++)
                        Expanded(child: _segment(context, index)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, int index) {
    final (_, label) = widget.segments[index];
    final enabled = _enabled(index);
    final selected = _selectedIndex == index;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      child: FocusRing(
        shape: AppShape.full,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: AppShape.full,
            onTap: enabled ? () => _choose(index) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44 - 2 * _inset),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                child: Center(
                  heightFactor: 1,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: selected)
                        .copyWith(
                          color: enabled || selected
                              ? widget.foregroundColor
                              : widget.disabledColor,
                        ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
