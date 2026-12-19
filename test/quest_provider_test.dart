import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/quest.dart';
import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/player_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';

void main() {
  group('QuestNotifier', () {
    late ProviderContainer container;

    const skillId = 'test-skill';
    const questId = 'test-quest';

    setUp(() {
      container = ProviderContainer();

      // Removes sample quests so tests start with clean data.
      final quests = container.read(questProvider);

      for (final quest in quests.quests) {
        quests.deleteQuest(quest.id);
      }

      // Removes sample skills so tests can create their own.
      final skills = container.read(skillProvider);

      for (final skill in skills.skills) {
        skills.deleteSkill(skill.id);
      }

      addTearDown(container.dispose);
    });

    // Creates a skill for quest tests.
    void createSkill({String id = skillId}) {
      container
          .read(skillProvider)
          .addSkill(
            Skill(
              id: id,
              name: 'Programming',
              description: 'Improve programming skills',
              category: SkillCategory.intellectual,
            ),
          );
    }

    // Creates a quest for testing.
    Quest createQuest({
      String id = questId,
      String title = 'Complete a coding challenge',
      int playerExpReward = 100,
      int skillExpReward = 50,
      List<String> skillIds = const [skillId],
      Map<String, int> skillExpAllocations = const {skillId: 50},
      DateTime? deadline,
      DateTime? completedAt,
    }) {
      return Quest(
        id: id,
        title: title,
        description: 'Complete a programming challenge.',
        difficulty: QuestDifficulty.medium,
        playerExpReward: playerExpReward,
        skillExpReward: skillExpReward,
        skillIds: skillIds,
        skillExpAllocations: skillExpAllocations,
        deadline: deadline,
        completedAt: completedAt,
      );
    }

    test('adds a new quest', () {
      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());

      expect(notifier.quests.length, 1);
      expect(notifier.getQuest(questId)!.title, 'Complete a coding challenge');
      expect(notifier.totalQuestCount, 1);
    });

    test('does not add a quest with a duplicate ID', () {
      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());
      notifier.addQuest(createQuest(title: 'Another quest'));

      expect(notifier.quests.length, 1);
      expect(notifier.getQuest(questId)!.title, 'Complete a coding challenge');
    });

    test('edits an existing active quest', () {
      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());
      notifier.editQuest(createQuest(title: 'Updated quest'));

      expect(notifier.getQuest(questId)!.title, 'Updated quest');
    });

    test('does not edit a quest that does not exist', () {
      final notifier = container.read(questProvider);

      notifier.editQuest(createQuest());

      expect(notifier.quests, isEmpty);
    });

    test('retrieves a quest by ID', () {
      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());

      expect(notifier.getQuest(questId), isNotNull);
      expect(notifier.getQuest('unknown'), isNull);
    });

    test('deletes a quest', () {
      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());
      notifier.deleteQuest(questId);

      expect(notifier.quests, isEmpty);
      expect(notifier.totalQuestCount, 0);
      expect(notifier.getQuest(questId), isNull);
    });

    test('generates unique quest IDs', () {
      final notifier = container.read(questProvider);

      final firstId = notifier.generateQuestId();
      final secondId = notifier.generateQuestId();

      expect(firstId, isNot(secondId));
    });

    test('validates a correct Skill EXP allocation', () {
      createSkill();

      final notifier = container.read(questProvider);

      expect(notifier.hasValidSkillExpAllocation(createQuest()), isTrue);
    });

    test('rejects duplicate associated skill IDs', () {
      createSkill();

      final notifier = container.read(questProvider);

      final quest = createQuest(
        skillIds: [skillId, skillId],
        skillExpAllocations: {skillId: 50},
      );

      expect(notifier.hasValidSkillExpAllocation(quest), isFalse);
    });

    test('rejects allocations for unassociated skills', () {
      createSkill();

      final notifier = container.read(questProvider);

      final quest = createQuest(
        skillExpAllocations: {skillId: 25, 'unassociated-skill': 25},
      );

      expect(notifier.hasValidSkillExpAllocation(quest), isFalse);
    });

    test('rejects missing skill allocations', () {
      createSkill();

      final notifier = container.read(questProvider);

      final quest = createQuest(skillExpAllocations: {});

      expect(notifier.hasValidSkillExpAllocation(quest), isFalse);
    });

    test('rejects negative Skill EXP rewards', () {
      createSkill();

      final notifier = container.read(questProvider);

      final quest = createQuest(
        skillExpReward: -50,
        skillExpAllocations: {skillId: -50},
      );

      expect(notifier.hasValidSkillExpAllocation(quest), isFalse);
    });

    test('rejects allocations that do not match the Skill EXP budget', () {
      createSkill();

      final notifier = container.read(questProvider);

      final quest = createQuest(
        skillExpReward: 50,
        skillExpAllocations: {skillId: 40},
      );

      expect(notifier.hasValidSkillExpAllocation(quest), isFalse);
    });

    test('rejects allocations for skills that no longer exist', () {
      final notifier = container.read(questProvider);

      expect(notifier.hasValidSkillExpAllocation(createQuest()), isFalse);
    });

    test('completes a quest and awards Player EXP', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());

      final result = notifier.markQuestComplete(questId);

      expect(result, isTrue);
      expect(container.read(playerProvider).player.exp, 0);
      expect(container.read(playerProvider).player.level, 2);
      expect(container.read(playerProvider).player.totalExpEarned, 100);
      expect(notifier.getQuest(questId)!.isDone, isTrue);
      expect(notifier.completedQuestCount, 1);
    });

    test('awards allocated Skill EXP without awarding it twice to player', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());
      notifier.markQuestComplete(questId);

      expect(container.read(skillProvider).getSkill(skillId)!.exp, 50);
      expect(container.read(playerProvider).player.exp, 0);
      expect(container.read(playerProvider).player.level, 2);
      expect(container.read(playerProvider).player.totalExpEarned, 100);
    });

    test('distributes Skill EXP across multiple associated skills', () {
      createSkill();
      createSkill(id: 'second-skill');

      final notifier = container.read(questProvider);

      notifier.addQuest(
        createQuest(
          skillIds: [skillId, 'second-skill'],
          skillExpReward: 100,
          skillExpAllocations: {skillId: 60, 'second-skill': 40},
        ),
      );

      notifier.markQuestComplete(questId);

      expect(container.read(skillProvider).getSkill(skillId)!.exp, 60);
      expect(container.read(skillProvider).getSkill('second-skill')!.exp, 40);
      expect(container.read(playerProvider).player.exp, 0);
      expect(container.read(playerProvider).player.level, 2);
      expect(container.read(playerProvider).player.totalExpEarned, 100);
    });

    test('preserves the quest deadline when completing a quest', () {
      createSkill();

      final notifier = container.read(questProvider);
      final deadline = DateTime(2027, 1, 1);

      notifier.addQuest(createQuest(deadline: deadline));
      notifier.markQuestComplete(questId);

      expect(notifier.getQuest(questId)!.deadline, deadline);
    });

    test('does not complete the same quest more than once', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());

      expect(notifier.markQuestComplete(questId), isTrue);
      expect(notifier.markQuestComplete(questId), isFalse);

      expect(notifier.completedQuestCount, 1);
      expect(container.read(playerProvider).player.totalExpEarned, 100);
      expect(container.read(skillProvider).getSkill(skillId)!.exp, 50);
    });

    test('does not complete a quest with a negative Player EXP reward', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest(playerExpReward: -100));

      expect(notifier.markQuestComplete(questId), isFalse);
      expect(notifier.getQuest(questId)!.isDone, isFalse);
      expect(container.read(playerProvider).player.totalExpEarned, 0);
      expect(notifier.completedQuestCount, 0);
    });

    test('does not complete a quest with an invalid Skill EXP allocation', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest(skillExpAllocations: {skillId: 25}));

      expect(notifier.markQuestComplete(questId), isFalse);
      expect(notifier.getQuest(questId)!.isDone, isFalse);
      expect(container.read(playerProvider).player.totalExpEarned, 0);
      expect(container.read(skillProvider).getSkill(skillId)!.exp, 0);
    });

    test('does not complete a quest that does not exist', () {
      final notifier = container.read(questProvider);

      expect(notifier.markQuestComplete('unknown'), isFalse);
      expect(notifier.completedQuestCount, 0);
    });

    test('does not edit a completed quest', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());
      notifier.markQuestComplete(questId);

      notifier.editQuest(createQuest(title: 'Updated quest'));

      expect(notifier.getQuest(questId)!.title, 'Complete a coding challenge');
      expect(notifier.getQuest(questId)!.isDone, isTrue);
    });

    test('updates completed quest count when a completed quest is deleted', () {
      createSkill();

      final notifier = container.read(questProvider);

      notifier.addQuest(createQuest());
      notifier.markQuestComplete(questId);

      expect(notifier.completedQuestCount, 1);

      notifier.deleteQuest(questId);

      expect(notifier.completedQuestCount, 0);
      expect(notifier.totalQuestCount, 0);
    });
  });
}
