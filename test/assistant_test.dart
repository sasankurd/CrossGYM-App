import 'package:crossgym/data/assistant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const facts = AssistantFacts(
    targetKcal: 2400,
    eatenKcal: 1500,
    proteinTarget: 140,
    proteinEaten: 80,
    nextDayName: 'Push',
    nextDayType: 'Gym',
    nextDayExercises: 5,
  );

  test('calories left comes from the numbers', () {
    final r = answer('How many calories do I have left?', facts);
    expect(r.text, contains('900 cal left'));
    expect(r.action, AssistantAction.openFuel);
  });

  test('over target is said plainly', () {
    final r = answer('calories', const AssistantFacts(targetKcal: 2000, eatenKcal: 2100));
    expect(r.text, contains('100 cal over'));
  });

  test('food sentences become a review action', () {
    final r = answer('I had two boiled eggs and a plate of rice', facts);
    expect(r.action, AssistantAction.logFood);
    expect(r.payload, contains('boiled eggs'));
  });

  test('next workout uses the plan', () {
    final r = answer('What should I train today?', facts);
    expect(r.text, contains('Push'));
    expect(r.action, AssistantAction.openTrain);
  });

  test('progress without data says so', () {
    expect(answer('how is my progress', facts).text, contains('not have enough'));
  });

  test('unknown questions get the help text', () {
    expect(answer('what is the weather', facts).text, contains('I can answer'));
  });
}
