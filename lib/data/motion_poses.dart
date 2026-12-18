import 'dart:math' as math;

import 'models.dart';

/// One body position, described by joint angles in degrees.
///
/// The figure faces right. Angles are measured from "straight down":
/// positive swings forward. [arm] is (shoulder, elbow bend) and [leg] is
/// (hip, knee bend). [rot] turns the whole body (-90 = lying on the back).
class Pose {
  const Pose({
    this.rot = 0,
    this.torso = 0,
    this.arm = const [0, 0],
    this.arm2,
    this.leg = const [0, 0],
    this.leg2,
    this.tilt = 0,
    this.anchor = Anchor.foot,
  });

  final double rot;
  final double torso;
  final List<double> arm;
  final List<double>? arm2;
  final List<double> leg;
  final List<double>? leg2;

  /// Foot tilt (heel up) in degrees.
  final double tilt;
  final Anchor anchor;
}

/// What keeps the figure still while it moves.
enum Anchor { foot, hip, hand }

/// What the figure holds or uses.
enum Prop { none, hold, bar }

/// Two poses the figure moves between, plus what it holds.
class Motion {
  const Motion(this.a, this.b, {this.prop = Prop.none, this.bench = false});
  final Pose a;
  final Pose b;
  final Prop prop;
  final bool bench;
}

const double _torso = 28, _ua = 15, _fa = 14, _th = 22, _sh = 21, _foot = 9;
const double kHeadRadius = 6.5;

/// Joint positions of a posed figure, in body units (y grows downward).
class Skeleton {
  const Skeleton({
    required this.hip,
    required this.shoulder,
    required this.head,
    required this.nearArm,
    required this.farArm,
    required this.nearLeg,
    required this.farLeg,
  });

  final (double, double) hip, shoulder, head;

  /// Each limb lists its joints: arm = elbow, wrist; leg = knee, ankle, toe.
  final List<(double, double)> nearArm, farArm, nearLeg, farLeg;

  Iterable<(double, double)> get all sync* {
    yield hip;
    yield shoulder;
    yield head;
    yield* nearArm;
    yield* farArm;
    yield* nearLeg;
    yield* farLeg;
  }
}

(double, double) _dir(double len, double deg) {
  final r = deg * math.pi / 180;
  return (len * math.sin(r), len * math.cos(r));
}

(double, double) _add((double, double) p, (double, double) q) =>
    (p.$1 + q.$1, p.$2 + q.$2);

/// Works out where every joint of [p] is (forward kinematics).
Skeleton skeletonOf(Pose p) {
  final t = p.torso * math.pi / 180;
  final shoulder = (_torso * math.sin(t), -_torso * math.cos(t));
  final head = (
    shoulder.$1 + (kHeadRadius + 3) * math.sin(t),
    shoulder.$2 - (kHeadRadius + 3) * math.cos(t),
  );
  List<(double, double)> arm(List<double> v) {
    final el = _add(shoulder, _dir(_ua, v[0]));
    final wr = _add(el, _dir(_fa, v[0] + v[1]));
    return [el, wr];
  }

  final tt = p.tilt * math.pi / 180;
  List<(double, double)> leg(List<double> v) {
    final kn = _dir(_th, v[0]);
    final an = _add(kn, _dir(_sh, v[0] - v[1]));
    final toe = (an.$1 + _foot * math.cos(tt), an.$2 + _foot * math.sin(tt));
    return [kn, an, toe];
  }

  final r = p.rot * math.pi / 180;
  final c = math.cos(r), s = math.sin(r);
  (double, double) rot((double, double) q) =>
      (q.$1 * c - q.$2 * s, q.$1 * s + q.$2 * c);

  final nearArm = [for (final q in arm(p.arm)) rot(q)];
  final farArm = [for (final q in arm(p.arm2 ?? p.arm)) rot(q)];
  final nearLeg = [for (final q in leg(p.leg)) rot(q)];
  final farLeg = [for (final q in leg(p.leg2 ?? p.leg)) rot(q)];
  final raw = Skeleton(
    hip: (0.0, 0.0),
    shoulder: rot(shoulder),
    head: rot(head),
    nearArm: nearArm,
    farArm: farArm,
    nearLeg: nearLeg,
    farLeg: farLeg,
  );
  final ground = raw.all.map((q) => q.$2).reduce(math.max);
  final (dx, dy) = switch (p.anchor) {
    Anchor.hip => (0.0, 0.0),
    Anchor.hand => (0.0, -raw.nearArm[1].$2),
    Anchor.foot => (-raw.nearLeg[1].$1, -ground),
  };
  (double, double) mv((double, double) q) => (q.$1 + dx, q.$2 + dy);
  return Skeleton(
    hip: mv(raw.hip),
    shoulder: mv(raw.shoulder),
    head: mv(raw.head),
    nearArm: [for (final q in raw.nearArm) mv(q)],
    farArm: [for (final q in raw.farArm) mv(q)],
    nearLeg: [for (final q in raw.nearLeg) mv(q)],
    farLeg: [for (final q in raw.farLeg) mv(q)],
  );
}

double _mix(double a, double b, double t) => a + (b - a) * t;

List<double> _mixList(List<double> a, List<double> b, double t) =>
    [for (var i = 0; i < a.length; i++) _mix(a[i], b[i], t)];

/// The pose [t] of the way (0 to 1) from [a] to [b].
Pose blendPose(Pose a, Pose b, double t) => Pose(
      rot: _mix(a.rot, b.rot, t),
      torso: _mix(a.torso, b.torso, t),
      arm: _mixList(a.arm, b.arm, t),
      arm2: _mixList(a.arm2 ?? a.arm, b.arm2 ?? b.arm, t),
      leg: _mixList(a.leg, b.leg, t),
      leg2: _mixList(a.leg2 ?? a.leg, b.leg2 ?? b.leg, t),
      tilt: _mix(a.tilt, b.tilt, t),
      anchor: a.anchor,
    );

const Map<String, Motion> kMotions = {
  'squat': Motion(
    Pose(arm: [80, 10]),
    Pose(torso: 38, arm: [85, 10], leg: [100, 112]),
    prop: Prop.hold,
  ),
  'lunge': Motion(
    Pose(),
    Pose(torso: 5, leg: [70, 100], leg2: [-30, 100]),
    prop: Prop.hold,
  ),
  'hinge': Motion(
    Pose(),
    Pose(torso: 62, leg: [25, 20]),
    prop: Prop.hold,
  ),
  'row': Motion(
    Pose(torso: 62, leg: [25, 20]),
    Pose(torso: 62, arm: [-25, 120], leg: [25, 20]),
    prop: Prop.hold,
  ),
  'bench': Motion(
    Pose(rot: -90, arm: [90, 0], leg: [60, 100], anchor: Anchor.hip),
    Pose(rot: -90, arm: [-30, 120], leg: [60, 100], anchor: Anchor.hip),
    prop: Prop.hold,
    bench: true,
  ),
  'press': Motion(
    Pose(arm: [-20, 150]),
    Pose(arm: [178, 0]),
    prop: Prop.hold,
  ),
  'pushup': Motion(
    Pose(rot: 78, arm: [-2, 0]),
    Pose(rot: 84, arm: [-40, 120]),
  ),
  'plank': Motion(
    Pose(rot: 82, arm: [0, 90]),
    Pose(rot: 80, arm: [0, 90]),
  ),
  'curl': Motion(
    Pose(arm: [0, 5]),
    Pose(arm: [4, 145]),
    prop: Prop.hold,
  ),
  'triceps': Motion(
    Pose(arm: [178, 150]),
    Pose(arm: [178, 0]),
    prop: Prop.hold,
  ),
  'raise': Motion(
    Pose(arm: [0, 5]),
    Pose(arm: [85, 5]),
    prop: Prop.hold,
  ),
  'shrug': Motion(
    Pose(arm: [0, 0]),
    Pose(arm: [0, 0], torso: 3),
    prop: Prop.hold,
  ),
  'crunch': Motion(
    Pose(rot: -90, leg: [60, 100], arm: [100, 0], anchor: Anchor.hip),
    Pose(rot: -90, torso: -45, leg: [60, 100], arm: [110, 0], anchor: Anchor.hip),
  ),
  'legraise': Motion(
    Pose(rot: -90, arm: [-5, 0], anchor: Anchor.hip),
    Pose(rot: -90, leg: [-90, 0], arm: [-5, 0], anchor: Anchor.hip),
  ),
  'bridge': Motion(
    Pose(rot: -90, leg: [60, 100], arm: [-5, 0], anchor: Anchor.hip),
    Pose(rot: -72, leg: [5, 95], arm: [-5, 0], anchor: Anchor.hip),
  ),
  'calf': Motion(
    Pose(),
    Pose(tilt: 55),
    prop: Prop.hold,
  ),
  'pullup': Motion(
    Pose(arm: [178, 0], leg: [10, 30], anchor: Anchor.hand),
    Pose(arm: [150, 110], leg: [10, 30], anchor: Anchor.hand),
    prop: Prop.bar,
  ),
  'run': Motion(
    Pose(torso: 10, arm: [-40, 90], arm2: [45, 90], leg: [55, 100], leg2: [-30, 60]),
    Pose(torso: 10, arm: [45, 90], arm2: [-40, 90], leg: [-30, 60], leg2: [55, 100]),
  ),
  'jump': Motion(
    Pose(arm: [0, 0]),
    Pose(arm: [160, 0], leg: [6, 0]),
  ),
  'stretch': Motion(
    Pose(arm: [170, 0]),
    Pose(torso: 70, arm: [20, 0], leg: [10, 0]),
  ),
};

/// Whether any of [words] starts a word in [s] (so 'roll' skips 'controlled').
bool _has(String s, List<String> words) => words.any(
      (w) => RegExp('(^|[^a-z])${RegExp.escape(w.trim())}').hasMatch(s),
    );

/// Picks the movement that best matches [e] (never null).
String motionKeyFor(Exercise e) {
  final n = ' ${e.name.toLowerCase()} ';
  final m = (e.muscle ?? '').toLowerCase();
  final sub = e.sub.toLowerCase();
  if (_has(n, ['stretch', 'foam', 'roll', 'mobility', 'yoga', 'pose'])) {
    return 'stretch';
  }
  if (_has(n, ['pull-up', 'pullup', 'pull up', 'chin-up', 'chin up',
      'muscle-up', 'pulldown', 'pull-down', 'pull down', 'hang'])) {
    return 'pullup';
  }
  if (_has(n, ['push-up', 'pushup', 'push up'])) return 'pushup';
  if (_has(n, ['plank', 'mountain climber', 'bear crawl', 'hollow', 'l-sit'])) {
    return 'plank';
  }
  if (_has(n, ['calf', 'heel raise', 'toe raise', 'tibialis'])) return 'calf';
  if (_has(n, ['leg raise', 'knee raise', 'flutter', 'scissor', 'bicycle',
      'leg lift', 'knee tuck'])) {
    return 'legraise';
  }
  if (_has(n, ['crunch', 'sit-up', 'sit up', 'situp', 'v-up', 'twist',
      'ab wheel', 'ab roller'])) {
    return 'crunch';
  }
  if (_has(n, ['bridge', 'hip thrust', 'glute kick', 'donkey', 'fire hydrant'])) {
    return 'bridge';
  }
  if (_has(n, ['shrug'])) return 'shrug';
  if (_has(n, ['upright row', 'face pull', 'lateral raise', 'front raise',
      'side raise', 'rear delt', 'reverse fly', 'reverse flye'])) {
    return 'raise';
  }
  if (_has(n, ['leg curl', 'hamstring curl'])) return 'hinge';
  if (_has(n, ['leg extension', 'leg press', 'squat', 'wall sit', 'thruster',
      'goblet', 'pistol', 'sissy', 'hack'])) {
    return 'squat';
  }
  if (_has(n, ['lunge', 'split', 'step-up', 'step up', 'step-ups'])) {
    return 'lunge';
  }
  if (_has(n, ['deadlift', 'romanian', 'good morning', 'swing', 'clean',
      'snatch', 'hyperextension', 'back extension', 'pull-through',
      'rack pull', 'pullover'])) {
    return 'hinge';
  }
  if (_has(n, [' row'])) return 'row';
  if (_has(n, ['curl'])) return 'curl';
  if (_has(n, ['triceps', 'tricep', 'pushdown', 'skull', 'kickback', 'dip',
      'extension'])) {
    return 'triceps';
  }
  if (_has(n, ['overhead', 'shoulder press', 'military', 'push press',
      'arnold', 'jerk', 'handstand'])) {
    return 'press';
  }
  if (_has(n, ['bench', 'chest press', 'fly', 'flye', 'crossover', 'pec deck',
      'press'])) {
    return m == 'shoulders' ? 'press' : 'bench';
  }
  if (_has(n, ['run', 'sprint', 'jog', 'walk', 'skip', 'high knee', 'climb',
      'cycling', 'bike', 'row machine'])) {
    return 'run';
  }
  if (_has(n, ['jack', 'jump', 'burpee', 'hop', 'box', 'skater'])) {
    return 'jump';
  }
  const byMuscle = {
    'chest': 'bench',
    'shoulders': 'press',
    'biceps': 'curl',
    'triceps': 'triceps',
    'forearms': 'curl',
    'abdominals': 'crunch',
    'quadriceps': 'squat',
    'hamstrings': 'hinge',
    'glutes': 'bridge',
    'calves': 'calf',
    'lats': 'pullup',
    'middle back': 'row',
    'lower back': 'hinge',
    'traps': 'shrug',
    'adductors': 'lunge',
    'abductors': 'lunge',
    'neck': 'shrug',
  };
  if (byMuscle[m] != null) return byMuscle[m]!;
  const bySub = {
    'chest': 'bench',
    'back': 'row',
    'shoulders': 'press',
    'arms': 'curl',
    'core': 'crunch',
    'glutes': 'bridge',
    'legs': 'squat',
    'lower body': 'squat',
    'run and walk': 'run',
    'cardio': 'run',
    'metcon': 'jump',
  };
  return bySub[sub] ?? 'squat';
}

/// The motion to animate for [e].
Motion motionFor(Exercise e) => kMotions[motionKeyFor(e)]!;

/// Radius of the weight disc held by the figure for [e], or 0 for none.
double propSize(Exercise e) {
  switch ((e.equipment ?? '').toLowerCase()) {
    case 'barbell':
    case 'ez bar':
      return 6.5;
    case 'dumbbell':
      return 4.5;
    case 'kettlebell':
      return 5.5;
    case 'medicine ball':
      return 6;
    default:
      return 0;
  }
}
