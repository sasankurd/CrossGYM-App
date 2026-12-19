import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/tokens.dart';
import '../../data/models.dart';
import '../../data/motion_poses.dart';
import '../../data/muscle_map.dart';

/// An animated side view of a figure doing [exercise], with the working
/// muscles colored in. Drawn in code, so it is original artwork and the
/// same style for every exercise.
class MotionFigure extends StatefulWidget {
  const MotionFigure({
    super.key,
    required this.exercise,
    required this.highlight,
    this.height = 220,
    this.animate = true,
  });

  final Exercise exercise;
  final MuscleHighlight highlight;
  final double height;

  /// Whether the figure loops between its two poses (else it holds the end).
  final bool animate;

  @override
  State<MotionFigure> createState() => _MotionFigureState();
}

class _MotionFigureState extends State<MotionFigure>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.of(context).disableAnimations || !widget.animate;
    if (still) {
      _c.stop();
      _c.value = 1;
      _started = false;
    } else if (!_started) {
      _started = true;
      _c.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant MotionFigure old) {
    super.didUpdateWidget(old);
    if (old.animate != widget.animate) didChangeDependencies();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = motionFor(widget.exercise);
    final disc = propSize(widget.exercise);
    return Semantics(
      label: 'Animation of ${widget.exercise.name}',
      excludeSemantics: true,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.container,
          borderRadius: BorderRadius.circular(16),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CustomPaint(
            size: Size.infinite,
            painter: _MotionPainter(
              motion: motion,
              highlight: widget.highlight,
              disc: disc,
              t: _c,
            ),
          ),
        ),
      ),
    );
  }
}

class _MotionPainter extends CustomPainter {
  _MotionPainter({
    required this.motion,
    required this.highlight,
    required this.disc,
    required this.t,
  })  : _boxA = skeletonOf(motion.a),
        _boxB = skeletonOf(motion.b),
        super(repaint: t);

  final Motion motion;
  final MuscleHighlight highlight;
  final double disc;
  final Animation<double> t;
  final Skeleton _boxA, _boxB;

  int _level(List<String> parts) {
    if (highlight.wholeBody) return 2;
    if (parts.any(highlight.primary.contains)) return 2;
    if (parts.any(highlight.secondary.contains)) return 1;
    return 0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final k = Curves.easeInOut.transform(t.value);
    final pose = blendPose(motion.a, motion.b, k);
    final s = skeletonOf(pose);

    // Fit both end poses in the box so the framing never jumps.
    final pts = [..._boxA.all, ..._boxB.all];
    var minX = pts.map((p) => p.$1).reduce(math.min) - 12;
    var maxX = pts.map((p) => p.$1).reduce(math.max) + 12;
    var minY = pts.map((p) => p.$2).reduce(math.min) - 12;
    var maxY = pts.map((p) => p.$2).reduce(math.max) + 14;
    final w = maxX - minX, h = maxY - minY;
    final sc = math.min(size.width / w, size.height / h) * 0.92;
    final ox = (size.width - w * sc) / 2 - minX * sc;
    final oy = (size.height - h * sc) / 2 - minY * sc;
    Offset o((double, double) p) => Offset(ox + p.$1 * sc, oy + p.$2 * sc);

    final ink = AppColors.gray400;
    final base = Paint()..color = AppColors.gray400.withValues(alpha: 0.28);
    final far = Paint()..color = AppColors.gray400.withValues(alpha: 0.16);
    final main = Paint()..color = AppColors.coral.withValues(alpha: 0.92);
    final help = Paint()..color = AppColors.amber.withValues(alpha: 0.8);
    Paint paintFor(int level, Paint plain) =>
        level == 2 ? main : (level == 1 ? help : plain);

    void limb(Offset a, Offset b, double wA, double wB, Paint p) {
      final d = b - a;
      final len = d.distance;
      if (len < 0.01) return;
      final n = Offset(-d.dy, d.dx) / len;
      final path = Path()
        ..moveTo(a.dx + n.dx * wA * sc / 2, a.dy + n.dy * wA * sc / 2)
        ..lineTo(b.dx + n.dx * wB * sc / 2, b.dy + n.dy * wB * sc / 2)
        ..lineTo(b.dx - n.dx * wB * sc / 2, b.dy - n.dy * wB * sc / 2)
        ..lineTo(a.dx - n.dx * wA * sc / 2, a.dy - n.dy * wA * sc / 2)
        ..close();
      canvas.drawPath(path, p);
      canvas.drawCircle(a, wA * sc / 2, p);
      canvas.drawCircle(b, wB * sc / 2, p);
    }

    // Floor, bench or bar.
    final line = Paint()
      ..color = ink.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final feet = motion.a.anchor == Anchor.foot;
    if (feet) {
      final y = o(s.nearLeg[2]).dy;
      canvas.drawLine(Offset(8, y + 1), Offset(size.width - 8, y + 1), line);
    }
    if (motion.bench) {
      final bc = o(s.hip);
      final r = Rect.fromLTWH(bc.dx - 36 * sc, bc.dy + 8 * sc, 70 * sc, 5 * sc);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = ink.withValues(alpha: 0.45));
      canvas.drawLine(Offset(8, r.bottom + 28 * sc),
          Offset(size.width - 8, r.bottom + 28 * sc), line);
    } else if (!feet && motion.prop != Prop.bar) {
      final y = o(s.hip).dy + 9 * sc;
      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), line);
    }
    if (motion.prop == Prop.bar) {
      final y = o(s.nearArm[1]).dy;
      canvas.drawLine(Offset(o(s.nearArm[1]).dx - 30 * sc, y),
          Offset(o(s.nearArm[1]).dx + 30 * sc, y), line..strokeWidth = 4);
    }

    // Far limbs first, then torso and head, then near limbs.
    final upperArm = _level(['biceps', 'triceps']);
    final foreArm = _level(['forearm']);
    final thigh = _level(['quadriceps', 'hamstring', 'adductors']);
    final shin = _level(['calves', 'tibialis']);
    void arm(List<(double, double)> j, Paint plainPaint, bool lit) {
      limb(o(s.shoulder), o(j[0]), 5.5, 4.5,
          lit ? paintFor(upperArm, plainPaint) : plainPaint);
      limb(o(j[0]), o(j[1]), 4.5, 3.4,
          lit ? paintFor(foreArm, plainPaint) : plainPaint);
    }

    void leg(List<(double, double)> j, Paint plainPaint, bool lit) {
      limb(o(s.hip), o(j[0]), 9, 6.5,
          lit ? paintFor(thigh, plainPaint) : plainPaint);
      limb(o(j[0]), o(j[1]), 6.5, 4.2,
          lit ? paintFor(shin, plainPaint) : plainPaint);
      limb(o(j[1]), o(j[2]), 3.2, 2.6, plainPaint);
    }

    arm(s.farArm, far, false);
    leg(s.farLeg, far, false);

    // Torso with chest / abs / back overlays.
    final hip = o(s.hip), sh = o(s.shoulder);
    limb(hip, sh, 13, 14, base);
    final axis = sh - hip;
    final len = axis.distance;
    final up = axis / len;
    final front = Offset(up.dy, -up.dx); // facing side of the torso
    Offset at(double f, double side) => hip + up * (len * f) + front * (side * sc);
    final chest = _level(['chest']);
    final abs = _level(['abs', 'obliques']);
    final back = _level(['upper-back', 'lower-back', 'trapezius']);
    if (chest > 0) limb(at(0.62, 3.5), at(0.88, 3.5), 6, 6, paintFor(chest, base));
    if (abs > 0) limb(at(0.14, 3.5), at(0.52, 3.5), 5.5, 5.5, paintFor(abs, base));
    if (back > 0) limb(at(0.16, -4), at(0.9, -4), 5.5, 6.5, paintFor(back, base));
    final glute = _level(['gluteal']);
    canvas.drawCircle(at(0.02, -3), 6.2 * sc, paintFor(glute, base));
    final delt = _level(['deltoids']);
    canvas.drawCircle(sh, 4.6 * sc, paintFor(delt, base));
    canvas.drawCircle(o(s.head), kHeadRadius * sc, base);
    // Neck.
    final neck = _level(['neck']);
    if (neck > 0) limb(sh, o(s.head), 3, 3, paintFor(neck, base));

    leg(s.nearLeg, base, true);
    arm(s.nearArm, base, true);

    // Weight in the hands.
    if (disc > 0 && motion.prop != Prop.none) {
      final w = o(s.nearArm[1]);
      canvas.drawCircle(w, disc * sc, Paint()..color = ink.withValues(alpha: 0.9));
      canvas.drawCircle(w, disc * sc * 0.45, Paint()..color = AppColors.container);
    }
  }

  @override
  bool shouldRepaint(_MotionPainter old) =>
      old.motion != motion || old.highlight != highlight || old.disc != disc;
}
