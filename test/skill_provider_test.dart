import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/providers/player_provider.dart';

void main() {
  group('SkillNotifier', () {
    late ProviderContainer container;

    const skillId = 'test-skill';

    setUp(() {
      container = ProviderContainer();

      // Removes sample skills so tests start with clean data.
      final skillNotifier = container.read(skillProvider);

      for (final skill in skillNotifier.skills) {
        skillNotifier.deleteSkill(skill.id);
      }

      addTearDown(container.dispose);
    });

    // Creates a skill for testing.
    Skill createSkill({
      String id = skillId,
      String name = 'Programming',
      int exp = 0,
      int level = 1,
    }) {
      return Skill(
        id: id,
        name: name,
        description: 'Improve programming skills',
        category: SkillCategory.intellectual,
        exp: exp,
        level: level,
      );
    }

    test('adds a new skill', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());

      expect(notifier.skills.length, 1);
      expect(notifier.getSkill(skillId)!.name, 'Programming');
    });

    test('edits an existing skill', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());

      notifier.editSkill(createSkill(name: 'Software Development'));

      expect(notifier.getSkill(skillId)!.name, 'Software Development');
    });

    test('does not edit a skill that does not exist', () {
      final notifier = container.read(skillProvider);

      notifier.editSkill(createSkill());

      expect(notifier.skills, isEmpty);
    });

    test('retrieves a skill by ID', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());

      expect(notifier.getSkill(skillId), isNotNull);
      expect(notifier.getSkill('unknown'), isNull);
    });

    test('deletes a skill', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());
      notifier.deleteSkill(skillId);

      expect(notifier.skills, isEmpty);
      expect(notifier.getSkill(skillId), isNull);
    });

    test('generates unique skill IDs', () {
      final notifier = container.read(skillProvider);

      final firstId = notifier.generateSkillId();
      final secondId = notifier.generateSkillId();

      expect(firstId, isNot(secondId));
    });

    test('awards EXP to a skill and player', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());
      notifier.addSkillExp(skillId, 50);

      expect(notifier.getSkill(skillId)!.exp, 50);
      expect(notifier.getSkill(skillId)!.level, 1);
      expect(container.read(playerProvider).player.exp, 50);
    });

    test('levels up a skill when enough EXP is earned', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());
      notifier.addSkillExp(skillId, 100);

      expect(notifier.getSkill(skillId)!.exp, 0);
      expect(notifier.getSkill(skillId)!.level, 2);
      expect(container.read(playerProvider).player.exp, 0);
      expect(container.read(playerProvider).player.level, 2);
    });

    test('handles multiple level-ups from a single EXP award', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());
      notifier.addSkillExp(skillId, 350);

      // 100 EXP reaches level 2, then 200 EXP reaches level 3.
      expect(notifier.getSkill(skillId)!.level, 3);
      expect(notifier.getSkill(skillId)!.exp, 50);
      expect(container.read(playerProvider).player.exp, 50);
      expect(container.read(playerProvider).player.level, 3);
    });

    test('awards skill EXP without awarding player EXP when requested', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());
      notifier.addSkillExp(skillId, 50, awardPlayerExp: false);

      expect(notifier.getSkill(skillId)!.exp, 50);
      expect(container.read(playerProvider).player.exp, 0);
    });

    test('does not award EXP to a skill that does not exist', () {
      final notifier = container.read(skillProvider);

      notifier.addSkillExp('unknown', 50);

      expect(notifier.skills, isEmpty);
      expect(container.read(playerProvider).player.exp, 0);
    });

    test('does not award zero or negative EXP', () {
      final notifier = container.read(skillProvider);

      notifier.addSkill(createSkill());

      notifier.addSkillExp(skillId, 0);
      notifier.addSkillExp(skillId, -50);

      expect(notifier.getSkill(skillId)!.exp, 0);
      expect(container.read(playerProvider).player.exp, 0);
    });
  });
}
