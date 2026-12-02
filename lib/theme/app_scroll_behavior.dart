import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Native Flutter physics tuned to feel closer to Lenis-style scrolling:
/// softer springs, lower fling acceleration, and gentler overscroll friction.
class DragHubSmoothScrollPhysics extends BouncingScrollPhysics {
  const DragHubSmoothScrollPhysics({super.parent});

  @override
  DragHubSmoothScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return DragHubSmoothScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  SpringDescription get spring =>
      const SpringDescription(mass: 0.7, stiffness: 105, damping: 18);

  @override
  double frictionFactor(double overscrollFraction) {
    // Keep the edge resistance progressive instead of stopping abruptly.
    final normalized = overscrollFraction.clamp(0.0, 1.0);
    return 0.48 * (1.0 - normalized) * (1.0 - normalized) + 0.08;
  }

  @override
  double carriedMomentum(double existingVelocity) {
    final velocity = existingVelocity.abs();
    final carried = velocity * 0.0000135;
    final capped = carried.clamp(0.0, 2800.0);
    return existingVelocity.sign * capped;
  }

  @override
  double get minFlingVelocity => 45.0;

  @override
  double get maxFlingVelocity => 6500.0;

  @override
  double get dragStartDistanceMotionThreshold => 3.0;
}

/// Consistent scroll behavior for the entire DragHub app.
///
/// Mouse/stylus dragging is enabled so the same behavior works on Chrome and
/// desktop targets.
class DragHubScrollBehavior extends MaterialScrollBehavior {
  const DragHubScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const DragHubSmoothScrollPhysics();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Pointer-wheel events on Chrome bypass most ScrollPhysics behavior and
    // jump the viewport immediately. This small viewport wrapper claims those
    // events and animates them toward a target, which gives wheel/trackpad
    // scrolling the same eased feel as touch flings.
    return _DragHubSmoothViewport(child: child);
  }
}

class _DragHubSmoothViewport extends StatefulWidget {
  const _DragHubSmoothViewport({required this.child});

  final Widget child;

  @override
  State<_DragHubSmoothViewport> createState() => _DragHubSmoothViewportState();
}

class _DragHubSmoothViewportState extends State<_DragHubSmoothViewport> {
  ScrollPosition? _position;
  double? _targetPixels;

  @override
  Widget build(BuildContext context) {
    _position = Scrollable.maybeOf(context)?.position;
    return Listener(onPointerSignal: _handlePointerSignal, child: widget.child);
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || _position == null) return;

    final position = _position!;
    if (!position.hasPixels ||
        position.maxScrollExtent <= position.minScrollExtent) {
      return;
    }

    final delta = event.scrollDelta.dy;
    if (delta == 0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      if (!mounted || !position.hasPixels) return;

      final current = _targetPixels ?? position.pixels;
      final target = (current + delta * .82).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      _targetPixels = target;

      position
          .animateTo(
            target,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (mounted &&
                position.hasPixels &&
                (position.pixels - target).abs() < .5) {
              _targetPixels = null;
            }
          });
    });
  }
}
