/// A CrossFit-style workout (WOD) generator. It picks movements you can do
/// with the equipment you have and sets reps for the format and level.
/// The loads are common starting points, not advice for your body: choose
/// weights you can move with good form.
library;

import 'dart:math' as math;

enum Equipment {
  dumbbells('Dumbbells'),
  kettlebell('Kettlebell'),
  barbell('Barbell'),
  pullUpBar('Pull-up bar'),
  box('Plyo box'),
  jumpRope('Jump rope'),
  rower('Rowing machine'),
  bike('Assault bike'),
  wallBall('Wall ball');

  const Equipment(this.label);
  final String label;
}

enum WodType {
  amrap('AMRAP', 'As many rounds as possible in a set time.'),
  emom('EMOM', 'Every minute on the minute: do one task, rest what is left.'),
  rounds('Rounds for time', 'Fixed rounds, as fast as you can.'),
  chipper('Chipper', 'One long list, chip through it from top to bottom.'),
  ladder('21-15-9', 'Two movements, three rounds of falling reps, for time.'),
  tabata('Tabata', '8 rounds of 20 seconds hard, 10 seconds rest.'),
  surprise('Surprise me', 'A random format.');

  const WodType(this.label, this.description);
  final String label;
  final String description;
}

enum WodLevel {
  scaled('Beginner'),
  intermediate('Intermediate'),
  rx('Rx');

  const WodLevel(this.label);
  final String label;
}

enum Pattern { squat, hinge, push, pull, core, cardio }

enum Unit { reps, cal, meters, seconds }

/// Weights for each level, as short text.
class Loads {
  const Loads(this.scaled, this.mid, this.rx);
  final String scaled, mid, rx;
  String of(WodLevel l) => switch (l) {
        WodLevel.scaled => scaled,
        WodLevel.intermediate => mid,
        WodLevel.rx => rx,
      };
}

class WodMove {
  const WodMove(
    this.name,
    this.slug,
    this.pattern,
    this.base, {
    this.needs = const {},
    this.minLevel = WodLevel.scaled,
    this.unit = Unit.reps,
    this.secPerRep = 2.5,
    this.loads,
  });

  final String name;

  /// Drawing in assets/art, or null.
  final String? slug;
  final Pattern pattern;

  /// Typical reps (or calories, meters, seconds) at intermediate level.
  final int base;
  final Set<Equipment> needs;
  final WodLevel minLevel;
  final Unit unit;

  /// Seconds each rep (or calorie, or meter) takes.
  final double secPerRep;
  final Loads? loads;
}

const kWodMoves = <WodMove>[
  // Bodyweight
  WodMove('Air squat', 'bodyweight-squat', Pattern.squat, 20, secPerRep: 1.8),
  WodMove('Push-up', 'push-up', Pattern.push, 12, secPerRep: 2.2),
  WodMove('Burpee', 'burpee', Pattern.cardio, 10, secPerRep: 4),
  WodMove('Walking lunge', 'walking-lunge', Pattern.squat, 20, secPerRep: 1.6),
  WodMove('Jump squat', 'jump-squat', Pattern.squat, 15, secPerRep: 2),
  WodMove('Jumping jack', 'jumping-jack', Pattern.cardio, 40, secPerRep: 1),
  WodMove('Mountain climber', 'mountain-climber', Pattern.core, 30, secPerRep: 1),
  WodMove('V-up', 'v-up', Pattern.core, 15, secPerRep: 2.2),
  WodMove('Hollow rock', 'hollow-rock', Pattern.core, 20,
      minLevel: WodLevel.intermediate, secPerRep: 1.8),
  WodMove('Plank hold', 'plank', Pattern.core, 40,
      unit: Unit.seconds, secPerRep: 1),
  WodMove('Pike push-up', 'pike-push-up', Pattern.push, 10,
      minLevel: WodLevel.intermediate, secPerRep: 2.5),
  WodMove('Handstand push-up', 'handstand-push-up', Pattern.push, 6,
      minLevel: WodLevel.rx, secPerRep: 4),
  WodMove('Wall walk', 'wall-walk', Pattern.push, 5,
      minLevel: WodLevel.rx, secPerRep: 6),
  WodMove('Pistol squat', 'pistol-squat', Pattern.squat, 8,
      minLevel: WodLevel.rx, secPerRep: 4),
  // Pull-up bar
  WodMove('Pull-up', 'pull-up', Pattern.pull, 8,
      needs: {Equipment.pullUpBar}, minLevel: WodLevel.intermediate, secPerRep: 3),
  WodMove('Chin-up', 'chin-up', Pattern.pull, 8,
      needs: {Equipment.pullUpBar}, minLevel: WodLevel.intermediate, secPerRep: 3),
  WodMove('Hanging knee raise', 'hanging-knee-raise', Pattern.core, 12,
      needs: {Equipment.pullUpBar}, secPerRep: 2.5),
  WodMove('Toes-to-bar', 'hanging-leg-raise', Pattern.core, 8,
      needs: {Equipment.pullUpBar}, minLevel: WodLevel.rx, secPerRep: 3.5),
  // Dumbbells
  WodMove('Dumbbell thruster', 'dumbbell-squat', Pattern.squat, 10,
      needs: {Equipment.dumbbells}, secPerRep: 3.2,
      loads: Loads('2 x 5 kg', '2 x 10 kg', '2 x 22 / 15 kg')),
  WodMove('Dumbbell deadlift', 'dumbbell-romanian-deadlift', Pattern.hinge, 12,
      needs: {Equipment.dumbbells}, secPerRep: 2.4,
      loads: Loads('2 x 8 kg', '2 x 15 kg', '2 x 24 / 16 kg')),
  WodMove('Dumbbell bent-over row', 'dumbbell-bent-over-row', Pattern.pull, 12,
      needs: {Equipment.dumbbells}, secPerRep: 2.4,
      loads: Loads('2 x 6 kg', '2 x 12 kg', '2 x 22 / 15 kg')),
  WodMove('Dumbbell snatch', 'barbell-one-arm-snatch', Pattern.hinge, 10,
      needs: {Equipment.dumbbells}, minLevel: WodLevel.intermediate,
      secPerRep: 3, loads: Loads('10 kg', '15 kg', '22.5 / 15 kg')),
  WodMove('Dumbbell lunge', 'walking-lunge', Pattern.squat, 16,
      needs: {Equipment.dumbbells}, secPerRep: 2,
      loads: Loads('2 x 5 kg', '2 x 10 kg', '2 x 22 / 15 kg')),
  // Kettlebell
  WodMove('Kettlebell swing', 'kettlebell-swing', Pattern.hinge, 20,
      needs: {Equipment.kettlebell}, secPerRep: 2,
      loads: Loads('8 kg', '16 kg', '24 / 16 kg')),
  WodMove('Goblet squat', 'goblet-squat', Pattern.squat, 15,
      needs: {Equipment.kettlebell}, secPerRep: 2.4,
      loads: Loads('8 kg', '16 kg', '24 / 16 kg')),
  WodMove('Kettlebell deadlift', 'kettlebell-romanian-deadlift', Pattern.hinge, 15,
      needs: {Equipment.kettlebell}, secPerRep: 2.2,
      loads: Loads('8 kg', '16 kg', '24 / 16 kg')),
  WodMove('Farmer carry', 'farmer-carry', Pattern.core, 40,
      needs: {Equipment.kettlebell}, unit: Unit.meters, secPerRep: 0.9,
      loads: Loads('2 x 8 kg', '2 x 16 kg', '2 x 24 / 16 kg')),
  // Barbell
  WodMove('Barbell thruster', 'front-squat', Pattern.squat, 10,
      needs: {Equipment.barbell}, minLevel: WodLevel.intermediate,
      secPerRep: 3.4, loads: Loads('20 kg', '30 / 20 kg', '43 / 30 kg')),
  WodMove('Deadlift', 'deadlift', Pattern.hinge, 10,
      needs: {Equipment.barbell}, secPerRep: 2.8,
      loads: Loads('40 / 30 kg', '60 / 40 kg', '100 / 70 kg')),
  WodMove('Front squat', 'front-squat', Pattern.squat, 10,
      needs: {Equipment.barbell}, minLevel: WodLevel.intermediate,
      secPerRep: 3, loads: Loads('20 kg', '40 / 30 kg', '60 / 43 kg')),
  WodMove('Overhead squat', 'overhead-squat', Pattern.squat, 8,
      needs: {Equipment.barbell}, minLevel: WodLevel.rx, secPerRep: 4,
      loads: Loads('20 kg', '30 / 20 kg', '43 / 30 kg')),
  WodMove('Push press', 'push-press', Pattern.push, 10,
      needs: {Equipment.barbell}, secPerRep: 2.8,
      loads: Loads('20 kg', '30 / 20 kg', '43 / 30 kg')),
  WodMove('Back squat', 'squat', Pattern.squat, 12,
      needs: {Equipment.barbell}, minLevel: WodLevel.intermediate,
      secPerRep: 3, loads: Loads('20 kg', '40 / 30 kg', '60 / 43 kg')),
  // Box
  WodMove('Box jump', 'jump-squat', Pattern.cardio, 12,
      needs: {Equipment.box}, secPerRep: 3,
      loads: Loads('40 cm', '50 cm', '60 / 50 cm')),
  WodMove('Step-up', 'step-up', Pattern.squat, 20,
      needs: {Equipment.box}, secPerRep: 1.8,
      loads: Loads('30 cm', '40 cm', '50 cm')),
  // Jump rope, rower, bike, wall ball
  WodMove('Single-unders', 'jump-rope', Pattern.cardio, 80,
      needs: {Equipment.jumpRope}, secPerRep: 0.55),
  WodMove('Double-unders', 'jump-rope', Pattern.cardio, 40,
      needs: {Equipment.jumpRope}, minLevel: WodLevel.rx, secPerRep: 0.9),
  WodMove('Row (calories)', 'rowing', Pattern.cardio, 15,
      needs: {Equipment.rower}, unit: Unit.cal, secPerRep: 3.6),
  WodMove('Assault bike (calories)', 'assault-bike', Pattern.cardio, 12,
      needs: {Equipment.bike}, unit: Unit.cal, secPerRep: 4),
  WodMove('Wall ball shot', 'goblet-squat', Pattern.squat, 15,
      needs: {Equipment.wallBall}, secPerRep: 3,
      loads: Loads('4 kg', '6 kg', '9 / 6 kg')),
];

/// One line of a WOD.
class WodItem {
  const WodItem(this.move, this.quantity, {this.load, this.when});

  final WodMove move;

  /// For example "12 reps", "15 cal", "40 m", "40 sec".
  final String quantity;
  final String? load;

  /// For EMOM and Tabata: which minute or block this line is.
  final String? when;

  String get text =>
      '${when == null ? '' : '$when: '}$quantity ${move.name}${load == null ? '' : ' ($load)'}';
}

class Wod {
  const Wod({
    required this.type,
    required this.level,
    required this.minutes,
    required this.title,
    required this.format,
    required this.items,
    required this.scoring,
  });

  final WodType type;
  final WodLevel level;
  final int minutes;
  final String title;

  /// The instruction line, for example "AMRAP 15 min".
  final String format;
  final List<WodItem> items;
  final String scoring;

  String toText() => [
        title,
        format,
        '',
        for (final i in items) '- ${i.text}',
        '',
        scoring,
      ].join('\n');
}

String _qty(WodMove m, int n) => switch (m.unit) {
      Unit.reps => '$n reps',
      Unit.cal => '$n cal',
      Unit.meters => '$n m',
      Unit.seconds => '$n sec',
    };

int _nice(num v, {bool coarse = false}) {
  final n = v.round();
  if (n >= 30 || coarse && n >= 20) return (n / 5).round() * 5;
  if (n >= 12) return (n / 2).round() * 2;
  return math.max(3, n);
}

double _mult(WodLevel l) => switch (l) {
      WodLevel.scaled => 0.7,
      WodLevel.intermediate => 1.0,
      WodLevel.rx => 1.25,
    };

/// Movements available with [equipment] at [level]. Bodyweight is always on.
List<WodMove> availableMoves(Set<Equipment> equipment, WodLevel level) => [
      for (final m in kWodMoves)
        if (m.minLevel.index <= level.index &&
            m.needs.every(equipment.contains))
          m,
    ];

List<WodMove> _pick(List<WodMove> pool, int n, math.Random r,
    Set<Equipment> equipment,
    {bool repsOnly = false}) {
  var candidates = [
    for (final m in pool)
      if (!repsOnly || m.unit == Unit.reps) m,
  ]..shuffle(r);
  final chosen = <WodMove>[];
  final used = <Pattern>{};
  // One movement per pattern first, for variety.
  for (final m in candidates) {
    if (chosen.length >= n) break;
    if (used.add(m.pattern) && !chosen.any((c) => c.slug == m.slug)) {
      chosen.add(m);
    }
  }
  for (final m in candidates) {
    if (chosen.length >= n) break;
    if (!chosen.contains(m) && !chosen.any((c) => c.slug == m.slug)) {
      chosen.add(m);
    }
  }
  // Use the equipment the person picked: swap one in if none was chosen.
  if (equipment.isNotEmpty &&
      chosen.isNotEmpty &&
      !chosen.any((m) => m.needs.isNotEmpty)) {
    final eq = candidates.where((m) => m.needs.isNotEmpty && !chosen.contains(m));
    if (eq.isNotEmpty) chosen[r.nextInt(chosen.length)] = eq.first;
  }
  candidates = chosen;
  return candidates..shuffle(r);
}

double _roundSeconds(List<WodMove> moves, double mult) => moves.fold(
    0.0,
    (s, m) =>
        s +
        (m.unit == Unit.seconds ? m.base : m.base * mult * m.secPerRep));

/// Builds a workout. Pass [random] with a seed for a repeatable result.
Wod generateWod({
  required WodType type,
  required Set<Equipment> equipment,
  required int minutes,
  required WodLevel level,
  math.Random? random,
}) {
  final r = random ?? math.Random();
  var t = type;
  if (t == WodType.surprise) {
    const options = [
      WodType.amrap,
      WodType.emom,
      WodType.rounds,
      WodType.chipper,
      WodType.ladder,
      WodType.tabata,
    ];
    t = options[r.nextInt(options.length)];
  }
  final pool = availableMoves(equipment, level);
  final mult = _mult(level);
  String? load(WodMove m) => m.loads?.of(level);
  String names(List<WodMove> ms) => ms.map((m) => m.name).join(', ');

  switch (t) {
    case WodType.amrap:
      final moves = _pick(pool, 3, r, equipment);
      final target = (minutes * 60 / 5).clamp(100.0, 220.0);
      final f = (target / _roundSeconds(moves, mult)).clamp(0.5, 1.5);
      return Wod(
        type: t,
        level: level,
        minutes: minutes,
        title: 'AMRAP $minutes: ${names(moves)}',
        format: 'AMRAP $minutes min',
        items: [
          for (final m in moves)
            WodItem(m, _qty(m, _nice(m.base * mult * f)), load: load(m)),
        ],
        scoring: 'Score: complete rounds plus extra reps in $minutes minutes. '
            'Move steadily and keep the same pace each round.',
      );
    case WodType.emom:
      var stations = 3;
      for (final s in [3, 4, 2, 5]) {
        if (minutes % s == 0) {
          stations = s;
          break;
        }
      }
      final moves = _pick(pool, stations, r, equipment);
      final items = <WodItem>[];
      for (var i = 0; i < moves.length; i++) {
        final m = moves[i];
        final n = m.unit == Unit.seconds
            ? 40
            : _nice((38 / m.secPerRep).clamp(m.base * 0.4, m.base * 1.4));
        final mins = [
          for (var k = i + 1; k <= minutes; k += stations) k,
        ];
        items.add(WodItem(m, _qty(m, n),
            load: load(m),
            when: 'Minute ${mins.length > 4 ? '${mins.take(3).join(', ')}...' : mins.join(', ')}'));
      }
      return Wod(
        type: t,
        level: level,
        minutes: minutes,
        title: 'EMOM $minutes: ${names(moves)}',
        format: 'EMOM $minutes min, $stations stations',
        items: items,
        scoring: 'Start each task at the top of its minute and rest until the '
            'next one. If you cannot finish in the minute, lower the reps.',
      );
    case WodType.rounds:
      final moves = _pick(pool, 3, r, equipment);
      final per = _roundSeconds(moves, mult);
      final rounds = (minutes * 60 * 0.8 / per).round().clamp(2, 8);
      return Wod(
        type: t,
        level: level,
        minutes: minutes,
        title: '$rounds rounds: ${names(moves)}',
        format: '$rounds rounds for time, time cap $minutes min',
        items: [
          for (final m in moves)
            WodItem(m, _qty(m, _nice(m.base * mult)), load: load(m)),
        ],
        scoring: 'Score: your finishing time. If the cap hits first, score '
            'the rounds and reps done.',
      );
    case WodType.chipper:
      final n = minutes >= 20 ? 6 : 5;
      final moves = _pick(pool, n, r, equipment);
      final total = _roundSeconds(moves, mult * 2.2);
      final f = (minutes * 60 * 0.85 / total).clamp(0.5, 1.6);
      return Wod(
        type: t,
        level: level,
        minutes: minutes,
        title: 'Chipper: ${names(moves)}',
        format: 'For time, time cap $minutes min (do each in order)',
        items: [
          for (final m in moves)
            WodItem(
              m,
              _qty(
                  m,
                  m.unit == Unit.seconds
                      ? 60
                      : _nice(m.base * mult * 2.2 * f, coarse: true)),
              load: load(m),
            ),
        ],
        scoring: 'Score: finishing time. Break reps early before you fail.',
      );
    case WodType.ladder:
      final moves = _pick(pool, 2, r, equipment, repsOnly: true);
      final scheme =
          level == WodLevel.scaled ? '15-10-5' : '21-15-9';
      return Wod(
        type: t,
        level: level,
        minutes: minutes,
        title: '$scheme: ${names(moves)}',
        format: '$scheme reps for time, time cap $minutes min',
        items: [
          for (final m in moves) WodItem(m, '$scheme reps', load: load(m)),
        ],
        scoring: 'Do all reps of the first movement, then all of the second, '
            'for each number. Score: finishing time.',
      );
    case WodType.tabata:
      final blocks = ((minutes + 1) ~/ 5).clamp(1, 4);
      final moves = _pick(pool, blocks, r, equipment);
      return Wod(
        type: t,
        level: level,
        minutes: blocks * 4 + (blocks - 1),
        title: 'Tabata: ${names(moves)}',
        format: '$blocks tabata block${blocks == 1 ? '' : 's'}: 8 rounds of 20 '
            'sec work, 10 sec rest (4 min each), 1 min rest between blocks',
        items: [
          for (var i = 0; i < moves.length; i++)
            WodItem(moves[i], 'max reps',
                load: load(moves[i]), when: 'Block ${i + 1}'),
        ],
        scoring: 'Score: your lowest round of reps in each block. Pick a pace '
            'you can hold for all 8 rounds.',
      );
    case WodType.surprise:
      throw StateError('unreachable');
  }
}
