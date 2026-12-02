import 'package:flutter/material.dart';

/// Motion timings shared by the canonical Flutter Web and Android app.
abstract final class MotionTokens {
  static const micro = Duration(milliseconds: 160);
  static const panel = Duration(milliseconds: 240);
  static const page = Duration(milliseconds: 320);
  static const easing = Cubic(0.2, 0.7, 0.2, 1);
}

/// A one-time, low-distance reveal for newly entered public content.
/// Reduced-motion settings keep content visible without translation or delay.
class MotionReveal extends StatefulWidget {
  const MotionReveal({
    super.key,
    required this.child,
    this.duration = MotionTokens.panel,
  });

  final Widget child;
  final Duration duration;

  @override
  State<MotionReveal> createState() => _MotionRevealState();
}

/// Fade-only transition for a small keyed state change, not a polling list.
class MotionSwitcher extends StatelessWidget {
  const MotionSwitcher({
    super.key,
    required this.child,
    this.duration = MotionTokens.micro,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : duration,
      switchInCurve: MotionTokens.easing,
      switchOutCurve: MotionTokens.easing,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}

/// AnimatedSize wrapper for an explicit user-triggered disclosure.
class MotionExpansion extends StatelessWidget {
  const MotionExpansion({
    super.key,
    required this.open,
    required this.child,
    this.duration = MotionTokens.panel,
  });

  final bool open;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ClipRect(
      child: AnimatedSize(
        alignment: Alignment.topCenter,
        duration: reduceMotion ? Duration.zero : duration,
        curve: MotionTokens.easing,
        child: open ? child : const SizedBox.shrink(),
      ),
    );
  }
}

class _MotionRevealState extends State<MotionReveal> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final shown = reduceMotion || _shown;
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: reduceMotion ? Duration.zero : widget.duration,
      curve: MotionTokens.easing,
      child: AnimatedSlide(
        offset: shown ? Offset.zero : const Offset(0, .025),
        duration: reduceMotion ? Duration.zero : widget.duration,
        curve: MotionTokens.easing,
        child: widget.child,
      ),
    );
  }
}
