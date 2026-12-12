import 'food_parser.dart';

/// The assistant's answers come from fixed rules over the person's own data.
/// It is not a language model and says so in the app.

enum AssistantAction { none, logFood, openAnalysis, openTrain, openFuel }

class AssistantReply {
  const AssistantReply(this.text,
      {this.action = AssistantAction.none, this.actionLabel, this.payload});

  final String text;
  final AssistantAction action;
  final String? actionLabel;

  /// For logFood: the sentence to review.
  final String? payload;
}

/// What the assistant knows, taken from the app at the moment of asking.
class AssistantFacts {
  const AssistantFacts({
    this.targetKcal,
    this.eatenKcal = 0,
    this.proteinTarget,
    this.proteinEaten = 0,
    this.nextDayName,
    this.nextDayType,
    this.nextDayExercises = 0,
    this.streakDays = 0,
    this.readiness = 1,
    this.suggestedType = 'Gym',
    this.lastWeekSessions = 0,
    this.insights = const [],
  });

  final int? targetKcal;
  final int eatenKcal;
  final int? proteinTarget;
  final double proteinEaten;
  final String? nextDayName;
  final String? nextDayType;
  final int nextDayExercises;
  final int streakDays;
  final double readiness;
  final String suggestedType;
  final int lastWeekSessions;
  final List<String> insights;
}

const assistantExamples = [
  'How many calories do I have left?',
  'What should I train today?',
  'How is my progress?',
  'Am I recovered?',
  'I had two eggs and a plate of rice',
];

const _help = 'I can answer from your own data: calories left, your next '
    'workout, progress and recovery. You can also tell me what you ate '
    '("I had two eggs and a plate of rice") and I will fill it in for you '
    'to confirm.';

bool _has(String q, List<String> words) =>
    words.any((w) => RegExp('\\b${RegExp.escape(w)}').hasMatch(q));

AssistantReply answer(String question, AssistantFacts f) {
  final q = question.toLowerCase().trim();
  if (q.isEmpty) return const AssistantReply(_help);

  final logVerb = RegExp(r'\b(i ate|i had|i ve had|ate|log|add|had)\b');
  if (logVerb.hasMatch(q)) {
    final parsed = parseMeal(question);
    if (parsed.foods.isNotEmpty) {
      final names = parsed.foods.map((p) => p.food.name).join(', ');
      return AssistantReply(
        'I found: $names. Check the amounts and add them.',
        action: AssistantAction.logFood,
        actionLabel: 'Review and add',
        payload: question,
      );
    }
  }

  if (_has(q, ['calorie', 'kcal', 'cal ', 'macro', 'protein', 'hungry']) ||
      RegExp(r'\beat\b').hasMatch(q)) {
    final t = f.targetKcal;
    if (t == null) {
      return const AssistantReply(
          'Finish the first-run questions so I can work out your calorie '
          'target.',
          action: AssistantAction.openFuel,
          actionLabel: 'Open Fuel');
    }
    final left = t - f.eatenKcal;
    final protein = f.proteinTarget == null
        ? ''
        : ' Protein: ${f.proteinEaten.round()} of ${f.proteinTarget} g.';
    return AssistantReply(
      left >= 0
          ? 'You have eaten ${f.eatenKcal} of $t cal today, so $left cal '
              'left.$protein'
          : 'You are ${-left} cal over your $t cal target today '
              '(${f.eatenKcal} eaten).$protein',
      action: AssistantAction.openFuel,
      actionLabel: 'Open Fuel',
    );
  }

  if (_has(q, ['progress', 'overload', 'stronger', 'volume', 'month',
      'improv'])) {
    if (f.insights.isEmpty) {
      return const AssistantReply(
          'I do not have enough logged sets yet. Finish workouts with Start '
          'workout and tick your sets, then I can compare your months.',
          action: AssistantAction.openAnalysis,
          actionLabel: 'Open analysis');
    }
    return AssistantReply(f.insights.take(3).join(' '),
        action: AssistantAction.openAnalysis, actionLabel: 'Open analysis');
  }

  if (_has(q, ['recover', 'tired', 'sore', 'rest', 'ready'])) {
    final pct = (f.readiness * 100).round();
    return AssistantReply(
      pct < 60
          ? 'Your readiness estimate is $pct%. You trained a lot in the last '
              'two days, so a recovery session or a rest day fits. This is a '
              'rough estimate from your logs, not a body measurement.'
          : 'Your readiness estimate is $pct%, so you are fine to train. '
              'This is a rough estimate from your logs, not a body '
              'measurement.',
    );
  }

  if (_has(q, ['train', 'workout', 'session', 'exercise', 'gym', 'next',
      'today'])) {
    final plan = f.nextDayName == null
        ? ''
        : 'Your plan says ${f.nextDayName} (${f.nextDayType}, '
            '${f.nextDayExercises} exercise'
            '${f.nextDayExercises == 1 ? '' : 's'}) is up next. ';
    final extra = f.readiness < 0.6
        ? 'You trained a lot recently, so consider recovery first.'
        : 'Outside the plan, ${f.suggestedType} is what you trained least '
            'this week.';
    return AssistantReply('$plan$extra',
        action: AssistantAction.openTrain, actionLabel: 'Open Train');
  }

  if (_has(q, ['streak', 'week', 'how many', 'consisten'])) {
    return AssistantReply(
        'Your streak is ${f.streakDays} day${f.streakDays == 1 ? '' : 's'} '
        'and you logged ${f.lastWeekSessions} session'
        '${f.lastWeekSessions == 1 ? '' : 's'} last week.');
  }

  return const AssistantReply(_help);
}
