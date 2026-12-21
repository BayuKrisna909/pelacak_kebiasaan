import 'package:flutter_test/flutter_test.dart';
import 'package:pelacak_kebiasaan/logic.dart';

void main() {
  final now = DateTime(2026, 3, 2);
  int streak(List<int> hariLalu) => hitungStreak(
      (d) => hariLalu.any((i) => mundur(now, i) == d), now);

  test('target air', () {
    expect(targetAir(60), 1800);
    expect(targetAir(55), 1650);
    expect(targetAir(61), 1850);
  });

  test('streak', () {
    expect(streak([1, 2, 3]), 3);
    expect(streak([2, 3]), 0);
    expect(streak([0, 2, 3]), 1);
  });
}
