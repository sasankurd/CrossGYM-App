import 'package:crossgym/data/block.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AMRAP lists one round', () {
    final t = blockNote(BlockMode.amrap, 12, [('Burpee', 10), ('Kettlebell Swing', 15)]);
    expect(t, contains('AMRAP 12 min'));
    expect(t, contains('- 15 Kettlebell Swing'));
  });

  test('EMOM takes turns across minutes', () {
    final t = blockNote(BlockMode.emom, 10, [('Burpee', 8), ('Pull Up', 6)]);
    expect(t, contains('Minute 2: 6 Pull Up'));
    expect(blockNote(BlockMode.emom, 6, [('Burpee', 8)]), contains('Every minute'));
    expect(blockTitle(BlockMode.emom, 10), 'EMOM 10 min');
  });
}
