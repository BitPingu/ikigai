import 'package:flutter_test/flutter_test.dart';
import 'package:ikigai/utils/streak_calculator.dart';

void main() {
  group('StreakCalculator', () {
    final today = DateTime(2026, 12, 18);

    test('returns zero streaks when there are no completions', () {
      final result = StreakCalculator.calculate([], today: today);

      expect(result.currentStreak, 0);
      expect(result.longestStreak, 0);
    });

    test('calculates consecutive completion days', () {
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 16),
        DateTime(2026, 12, 17),
        DateTime(2026, 12, 18),
      ], today: today);

      expect(result.currentStreak, 3);
      expect(result.longestStreak, 3);
    });

    test('maintains streak when the last completion was yesterday', () {
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 16),
        DateTime(2026, 12, 17),
      ], today: today);

      expect(result.currentStreak, 2);
      expect(result.longestStreak, 2);
    });

    test('resets current streak after a missed day', () {
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 15),
        DateTime(2026, 12, 16),
      ], today: today);

      expect(result.currentStreak, 0);
      expect(result.longestStreak, 2);
    });

    test('preserves longest streak after a break', () {
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 11),
        DateTime(2026, 12, 12),
        DateTime(2026, 12, 17),
        DateTime(2026, 12, 18),
      ], today: today);

      expect(result.currentStreak, 2);
      expect(result.longestStreak, 3);
    });

    test('ignores multiple completions on the same day', () {
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 16, 9),
        DateTime(2026, 12, 16, 18),
        DateTime(2026, 12, 17),
        DateTime(2026, 12, 18),
      ], today: today);

      expect(result.currentStreak, 3);
      expect(result.longestStreak, 3);
    });

    test('returns zero current streak for a future completion date', () {
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 19),
      ], today: today);

      expect(result.currentStreak, 0);
      expect(result.longestStreak, 1);
    });
  });
}
