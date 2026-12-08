import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// MindEase motion: few, calm, meaningful animations (150–400 ms). Every
/// animated widget asks [Motion.reduced] first: when the phone's "reduce
/// motion" / "remove animations" setting is on, things simply appear.
class Motion {
  const Motion._();

  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);

  /// Calm ease-out for things that arrive; ease-in-out for things that move.
  static const enter = Curves.easeOutCubic;
  static const move = Curves.easeInOutCubic;

  /// The phone asks for less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or zero with reduce motion on.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}

/// Fades in and rises a few pixels once, when first built. [delay] staggers
/// a list (e.g. 40 ms × index).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = Motion.medium,
    this.offset = const Offset(0, 0.04),
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Start position as a fraction of the child's size.
  final Offset offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Motion.enter,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Motion.reduced(context)) {
      _c.value = 1;
    } else if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _t,
      child: SlideTransition(
        position: Tween(begin: widget.offset, end: Offset.zero).animate(_t),
        child: widget.child,
      ),
    );
  }
}

/// Grows from 0.85 to 1 with a soft fade (icons, badges, the check mark).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.duration = Motion.slow});

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, duration),
      curve: Curves.easeOutBack,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
      ),
    );
  }
}

/// A number that counts up to [value] (the result score, admin KPI cards).
/// [format] turns the running value into text.
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = const Duration(milliseconds: 700),
    this.textAlign,
  });

  final double value;
  final String Function(double v) format;
  final TextStyle? style;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: Motion.of(context, duration),
      curve: Motion.enter,
      // The final text is the semantics label, never a half-way number.
      builder: (_, v, _) => Semantics(
        label: format(value),
        excludeSemantics: true,
        child: Text(format(v), style: style, textAlign: textAlign),
      ),
    );
  }
}

/// Grows a bar / fill from 0 to [value] (0–1) once.
class GrowIn extends StatelessWidget {
  const GrowIn({
    super.key,
    required this.value,
    required this.builder,
    this.duration = Motion.slow,
    this.delay = Duration.zero,
  });

  final double value;
  final Widget Function(BuildContext context, double value) builder;
  final Duration duration;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final d = Motion.of(context, duration + delay);
    final start = d == Duration.zero
        ? 0.0
        : delay.inMicroseconds / d.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: d,
      curve: Interval(start.clamp(0, 0.9), 1, curve: Motion.enter),
      builder: (context, v, _) => builder(context, v),
    );
  }
}

/// A teal check mark that draws itself in a soft circle (saved, booked…).
class SuccessCheck extends StatelessWidget {
  const SuccessCheck({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, const Duration(milliseconds: 450)),
      curve: Motion.enter,
      builder: (_, t, _) => CustomPaint(
        key: const ValueKey('success-check'),
        size: Size.square(size),
        painter: _CheckPainter(t),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r * (0.8 + 0.2 * t.clamp(0, 1)),
      Paint()..color = AppColors.bgGreen,
    );
    final path = Path()
      ..moveTo(size.width * 0.30, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.66)
      ..lineTo(size.width * 0.72, size.height * 0.38);
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * t.clamp(0, 1));
    canvas.drawPath(
      drawn,
      Paint()
        ..color = AppColors.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.07
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t;
}
