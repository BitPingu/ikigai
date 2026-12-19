import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/skill_activity.dart';
import 'package:ikigai/models/skill_activity_completion.dart';
import 'package:ikigai/providers/date_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/utils/streak_calculator.dart';

class SkillActivityNotifier extends ChangeNotifier {
  // Provides access to other application providers.
  final Ref ref;

  // Stores the current simulated date locally.
  DateTime _currentDate;

  // Provides read-only access to the current simulated date.
  DateTime get currentDate => _currentDate;

  // Initializes and listens for changes to the simulated date.
  SkillActivityNotifier(this.ref)
    : _currentDate = ref.read(dateProvider).currentDate {
    // Updates the local date and refreshes the UI when the date changes.
    ref.listen(dateProvider, (previous, next) {
      _currentDate = next.currentDate;
      notifyListeners();
    });
  }

  // Stores the user's reusable skill activities.
  final List<SkillActivity> _activities = [
    const SkillActivity(
      id: '0',
      skillId: '0',
      title: 'Complete a workout',
      description: 'Exercise to build strength and endurance.',
      expReward: 20,
      scheduledDays: [1, 3, 5],
    ),
    const SkillActivity(
      id: '1',
      skillId: '1',
      title: 'Solve a coding problem',
      description: 'Practice problem-solving with a coding challenge.',
      expReward: 15,
      scheduledDays: [1, 2, 3, 4, 5],
    ),
    const SkillActivity(
      id: '2',
      skillId: '2',
      title: 'Practice guitar',
      description: 'Spend 20 minutes practicing guitar.',
      expReward: 15,
      scheduledDays: [1, 2, 3, 4, 5, 6, 7],
    ),
    const SkillActivity(
      id: '3',
      skillId: '3',
      title: 'Have a meaningful conversation',
      description: 'Connect with someone through a thoughtful conversation.',
      expReward: 10,
      scheduledDays: [],
    ),
    const SkillActivity(
      id: '4',
      skillId: '4',
      title: 'Meditate for 10 minutes',
      description: 'Take time to practice mindfulness and reflection.',
      expReward: 10,
      scheduledDays: [1, 2, 3, 4, 5, 6, 7],
    ),
  ];

  // Stores individual activity completion records.
  final List<SkillActivityCompletion> _completions = [];

  // Provides read-only access to activity definitions.
  List<SkillActivity> get activities =>
      List<SkillActivity>.unmodifiable(_activities);

  // Provides read-only access to completion history.
  List<SkillActivityCompletion> get completions =>
      List<SkillActivityCompletion>.unmodifiable(_completions);

  // Generates unique IDs for new activities and completion records.
  int _nextActivityId = 5;
  int _nextCompletionId = 0;

  String generateActivityId() {
    return (_nextActivityId++).toString();
  }

  String generateCompletionId() {
    return (_nextCompletionId++).toString();
  }

  // Adds a new activity to a skill.
  void addActivity(SkillActivity activity) {
    final skill = ref.read(skillProvider).getSkill(activity.skillId);

    if (skill == null) return;

    _activities.add(activity);
    notifyListeners();
  }

  // Updates an existing activity using its ID.
  void editActivity(SkillActivity activity) {
    final index = _activities.indexWhere((item) => item.id == activity.id);

    if (index == -1) return;

    _activities[index] = activity;
    notifyListeners();
  }

  // Retrieves an activity by its ID.
  SkillActivity? getActivity(String activityId) {
    for (final activity in _activities) {
      if (activity.id == activityId) return activity;
    }

    return null;
  }

  // Checks whether an activity is scheduled for the current day.
  bool isActivityScheduledToday(String activityId) {
    final activity = getActivity(activityId);

    if (activity == null) return false;

    // Activities without a schedule can be completed any day.
    if (activity.scheduledDays.isEmpty) return true;

    // DateTime.weekday uses 1 for Monday through 7 for Sunday.
    return activity.scheduledDays.contains(currentDate.weekday);
  }

  // Deletes an activity without removing its completion history.
  void deleteActivity(String activityId) {
    final index = _activities.indexWhere(
      (activity) => activity.id == activityId,
    );

    if (index == -1) return;

    _activities.removeAt(index);
    notifyListeners();
  }

  // Records an activity completion and awards EXP.
  void completeActivity(String activityId) {
    final activity = getActivity(activityId);

    if (activity == null) return;

    final skill = ref.read(skillProvider).getSkill(activity.skillId);

    if (skill == null) return;

    final now = currentDate;

    // Prevents completion on an unscheduled day.
    if (!isActivityScheduledToday(activityId)) return;

    // Prevents an activity from being completed more than once per day.
    final alreadyCompleted = _completions.any((completion) {
      return completion.activityId == activityId &&
          completion.completedAt.year == now.year &&
          completion.completedAt.month == now.month &&
          completion.completedAt.day == now.day;
    });

    if (alreadyCompleted) return;

    // Creates a permanent record of this completion.
    final completion = SkillActivityCompletion(
      id: generateCompletionId(),
      activityId: activity.id,
      skillId: activity.skillId,
      activityTitle: activity.title,
      completedAt: now,
      expEarned: activity.expReward,
    );

    _completions.add(completion);

    // Awards EXP to the associated skill and player.
    ref.read(skillProvider).addSkillExp(activity.skillId, activity.expReward);

    notifyListeners();
  }

  // Retrieves activities belonging to a specific skill.
  List<SkillActivity> getActivitiesForSkill(String skillId) {
    return _activities
        .where((activity) => activity.skillId == skillId)
        .toList();
  }

  // Retrieves completion history for a specific skill.
  List<SkillActivityCompletion> getCompletionsForSkill(String skillId) {
    return _completions
        .where((completion) => completion.skillId == skillId)
        .toList();
  }

  // Retrieves completion history for a specific date.
  List<SkillActivityCompletion> getCompletionsForDate(DateTime date) {
    return _completions.where((completion) {
      return completion.completedAt.year == date.year &&
          completion.completedAt.month == date.month &&
          completion.completedAt.day == date.day;
    }).toList();
  }

  // Calculates the current and longest streak for a specific skill.
  StreakResult getSkillStreak(String skillId) {
    final dates = getCompletionsForSkill(
      skillId,
    ).map((completion) => completion.completedAt);

    return StreakCalculator.calculate(dates, today: currentDate);
  }

  // Calculates the current and longest streak for a specific activity.
  StreakResult getActivityStreak(String activityId) {
    final dates = _completions
        .where((completion) => completion.activityId == activityId)
        .map((completion) => completion.completedAt);

    return StreakCalculator.calculate(dates, today: currentDate);
  }

  // Calculates the current and longest streak across all skills.
  StreakResult getPlayerStreak() {
    final dates = _completions.map((completion) => completion.completedAt);

    return StreakCalculator.calculate(dates, today: currentDate);
  }
}

// Provides shared access to skill activities and completion history.
final skillActivityProvider = ChangeNotifierProvider<SkillActivityNotifier>(
  (ref) => SkillActivityNotifier(ref),
);
