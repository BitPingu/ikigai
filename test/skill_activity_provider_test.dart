import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/skill.dart';
import 'package:ikigai/models/skill_activity.dart';
import 'package:ikigai/providers/date_provider.dart';
import 'package:ikigai/providers/skill_activity_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/providers/player_provider.dart';

void main() {
  group('SkillActivityNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('allows activities without a schedule to be completed any day', () {
      final skillNotifier = container.read(skillProvider);
      final activityNotifier = container.read(skillActivityProvider);

      skillNotifier.addSkill(
        const Skill(
          id: '1',
          name: 'Programming',
          description: 'Improve programming skills',
          category: SkillCategory.intellectual,
        ),
      );

      activityNotifier.addActivity(
        const SkillActivity(id: '1', skillId: '1', title: 'Practice coding'),
      );

      expect(activityNotifier.isActivityScheduledToday('1'), isTrue);

      activityNotifier.completeActivity('1');

      expect(activityNotifier.completions.length, 1);
    });

    test('only allows activities to be completed on scheduled days', () {
      final skillNotifier = container.read(skillProvider);
      final activityNotifier = container.read(skillActivityProvider);

      skillNotifier.addSkill(
        const Skill(
          id: '1',
          name: 'Programming',
          description: 'Improve programming skills',
          category: SkillCategory.intellectual,
        ),
      );

      activityNotifier.addActivity(
        const SkillActivity(
          id: '1',
          skillId: '1',
          title: 'Practice coding',
          scheduledDays: [1], // Monday
        ),
      );

      // Uses the current simulated date.
      final currentDate = container.read(dateProvider).currentDate;

      // Advances to the next Monday if necessary.
      final daysUntilMonday = (1 - currentDate.weekday) % 7;

      for (var i = 0; i < daysUntilMonday; i++) {
        container.read(dateProvider).nextDay();
      }

      expect(activityNotifier.isActivityScheduledToday('1'), isTrue);

      activityNotifier.completeActivity('1');

      expect(activityNotifier.completions.length, 1);

      // Advances to Tuesday.
      container.read(dateProvider).nextDay();

      expect(activityNotifier.isActivityScheduledToday('1'), isFalse);

      activityNotifier.completeActivity('1');

      expect(activityNotifier.completions.length, 1);
    });

    test('does not award EXP or record completion on unscheduled days', () {
      final skillNotifier = container.read(skillProvider);
      final activityNotifier = container.read(skillActivityProvider);

      skillNotifier.addSkill(
        const Skill(
          id: '1',
          name: 'Programming',
          description: 'Improve programming skills',
          category: SkillCategory.intellectual,
        ),
      );

      activityNotifier.addActivity(
        const SkillActivity(
          id: '1',
          skillId: '1',
          title: 'Practice coding',
          expReward: 20,
          scheduledDays: [1], // Monday
        ),
      );

      // Uses the current simulated date.
      final currentDate = container.read(dateProvider).currentDate;

      // Advances to Tuesday.
      final daysUntilTuesday = (2 - currentDate.weekday + 7) % 7;

      for (var i = 0; i < daysUntilTuesday; i++) {
        container.read(dateProvider).nextDay();
      }

      activityNotifier.completeActivity('1');

      expect(activityNotifier.completions, isEmpty);
      expect(skillNotifier.getSkill('1')!.exp, 0);
      expect(container.read(playerProvider).player.exp, 0);
    });
  });
}
