class StreakResult {
  final int currentStreak;
  final int longestStreak;

  const StreakResult({
    required this.currentStreak,
    required this.longestStreak,
  });
}

class StreakCalculator {
  // Calculates streaks from a collection of completion dates.
  static StreakResult calculate(
    Iterable<DateTime> completionDates, {
    DateTime? today,
  }) {
    if (completionDates.isEmpty) {
      return const StreakResult(currentStreak: 0, longestStreak: 0);
    }

    // Normalizes dates to remove their time components.
    final dates =
        completionDates
            .map((date) => DateTime(date.year, date.month, date.day))
            .toSet()
            .toList()
          ..sort();

    int longestStreak = 1;
    int currentSequence = 1;

    // Finds the longest sequence of consecutive completion days.
    for (int i = 1; i < dates.length; i++) {
      final difference = dates[i].difference(dates[i - 1]).inDays;

      if (difference == 1) {
        currentSequence++;
      } else {
        currentSequence = 1;
      }

      if (currentSequence > longestStreak) {
        longestStreak = currentSequence;
      }
    }

    // Determines whether the latest completion maintains an active streak.
    final referenceDate = today ?? DateTime.now();
    final normalizedToday = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );

    final daysSinceLastCompletion = normalizedToday
        .difference(dates.last)
        .inDays;

    int currentStreak = 0;

    if (daysSinceLastCompletion >= 0 && daysSinceLastCompletion <= 1) {
      currentStreak = currentSequence;
    }

    return StreakResult(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
    );
  }
}
