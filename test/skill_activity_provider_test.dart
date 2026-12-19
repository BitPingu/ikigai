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

    const skillId = 'test-skill';
    const activityId = 'test-activity';

    setUp(() {
      container = ProviderContainer();

      // Removes sample activities so tests start with clean data.
      final activities = container.read(skillActivityProvider);

      for (final activity in activities.activities) {
        activities.deleteActivity(activity.id);
      }

      // Removes sample skills so tests can create their own.
      final skills = container.read(skillProvider);

      for (final skill in skills.skills) {
        skills.deleteSkill(skill.id);
      }

      addTearDown(container.dispose);
    });

    // Creates a skill for activity tests.
    void createSkill() {
      container
          .read(skillProvider)
          .addSkill(
            const Skill(
              id: skillId,
              name: 'Programming',
              description: 'Improve programming skills',
              category: SkillCategory.intellectual,
            ),
          );
    }

    test('allows activities without a schedule to be completed any day', () {
      createSkill();

      final activityNotifier = container.read(skillActivityProvider);

      activityNotifier.addActivity(
        const SkillActivity(
          id: activityId,
          skillId: skillId,
          title: 'Practice coding',
        ),
      );

      expect(activityNotifier.isActivityScheduledToday(activityId), isTrue);

      activityNotifier.completeActivity(activityId);

      expect(activityNotifier.completions.length, 1);
    });

    test('only allows activities to be completed on scheduled days', () {
      createSkill();

      final activityNotifier = container.read(skillActivityProvider);

      activityNotifier.addActivity(
        const SkillActivity(
          id: activityId,
          skillId: skillId,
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

      expect(activityNotifier.isActivityScheduledToday(activityId), isTrue);

      activityNotifier.completeActivity(activityId);

      expect(activityNotifier.completions.length, 1);

      // Advances to Tuesday.
      container.read(dateProvider).nextDay();

      expect(activityNotifier.isActivityScheduledToday(activityId), isFalse);

      activityNotifier.completeActivity(activityId);

      expect(activityNotifier.completions.length, 1);
    });

    test('does not award EXP or record completion on unscheduled days', () {
      createSkill();

      final activityNotifier = container.read(skillActivityProvider);
      final skillNotifier = container.read(skillProvider);

      activityNotifier.addActivity(
        const SkillActivity(
          id: activityId,
          skillId: skillId,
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

      activityNotifier.completeActivity(activityId);

      expect(activityNotifier.completions, isEmpty);
      expect(skillNotifier.getSkill(skillId)!.exp, 0);
      expect(container.read(playerProvider).player.exp, 0);
    });

    test('awards EXP to both the skill and player', () {
      createSkill();

      final activityNotifier = container.read(skillActivityProvider);
      final skillNotifier = container.read(skillProvider);

      activityNotifier.addActivity(
        const SkillActivity(
          id: activityId,
          skillId: skillId,
          title: 'Practice coding',
          expReward: 20,
        ),
      );

      activityNotifier.completeActivity(activityId);

      expect(skillNotifier.getSkill(skillId)!.exp, 20);
      expect(container.read(playerProvider).player.exp, 20);
    });

    test(
      'prevents an activity from being completed more than once per day',
      () {
        createSkill();

        final activityNotifier = container.read(skillActivityProvider);

        activityNotifier.addActivity(
          const SkillActivity(
            id: activityId,
            skillId: skillId,
            title: 'Practice coding',
            expReward: 20,
          ),
        );

        activityNotifier.completeActivity(activityId);
        activityNotifier.completeActivity(activityId);

        expect(activityNotifier.completions.length, 1);
        expect(container.read(skillProvider).getSkill(skillId)!.exp, 20);
        expect(container.read(playerProvider).player.exp, 20);
      },
    );

    test('records the activity title and EXP earned in completion history', () {
      createSkill();

      final activityNotifier = container.read(skillActivityProvider);

      activityNotifier.addActivity(
        const SkillActivity(
          id: activityId,
          skillId: skillId,
          title: 'Practice coding',
          expReward: 25,
        ),
      );

      activityNotifier.completeActivity(activityId);

      final completion = activityNotifier.completions.single;

      expect(completion.activityId, activityId);
      expect(completion.skillId, skillId);
      expect(completion.activityTitle, 'Practice coding');
      expect(completion.expEarned, 25);
    });
  });
}
