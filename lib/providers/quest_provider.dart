import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/quest.dart';
import 'package:ikigai/providers/player_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';

class QuestNotifier extends ChangeNotifier {
  // Provides access to other application providers.
  final Ref ref;

  QuestNotifier(this.ref);

  // Stores all quests, including completed quests.
  final List<Quest> _quests = [
    const Quest(
      id: '0',
      title: 'Complete a workout',
      description: 'Finish a workout to improve your physical fitness.',
      difficulty: QuestDifficulty.medium,
      playerExpReward: 100,
      skillExpReward: 50,
      skillIds: ['0'],
      skillExpAllocations: {'0': 50},
    ),
    const Quest(
      id: '1',
      title: 'Solve 5 coding problems',
      description:
          'Practice problem-solving by completing five coding challenges.',
      difficulty: QuestDifficulty.hard,
      playerExpReward: 200,
      skillExpReward: 100,
      skillIds: ['1'],
      skillExpAllocations: {'1': 100},
    ),
    const Quest(
      id: '2',
      title: 'Practice guitar',
      description: 'Spend at least 30 minutes practicing guitar.',
      difficulty: QuestDifficulty.easy,
      playerExpReward: 50,
      skillExpReward: 25,
      skillIds: ['2'],
      skillExpAllocations: {'2': 25},
    ),
    const Quest(
      id: '3',
      title: 'Have a meaningful conversation',
      description: 'Connect with someone through a thoughtful conversation.',
      difficulty: QuestDifficulty.medium,
      playerExpReward: 100,
      skillExpReward: 50,
      skillIds: ['3'],
      skillExpAllocations: {'3': 50},
    ),
    const Quest(
      id: '4',
      title: 'Meditate for 10 minutes',
      description: 'Take some time to practice mindfulness and reflection.',
      difficulty: QuestDifficulty.easy,
      playerExpReward: 50,
      skillExpReward: 25,
      skillIds: ['4'],
      skillExpAllocations: {'4': 25},
    ),
  ];

  // Provides read-only access to the current quests.
  List<Quest> get quests => List<Quest>.unmodifiable(_quests);

  // Tracks quest completion progress.
  int _completedQuestCount = 0;

  int get completedQuestCount => _completedQuestCount;
  int get totalQuestCount => _quests.length;

  // Generates unique IDs for newly created quests.
  int _nextQuestId = 5;

  String generateQuestId() {
    return (_nextQuestId++).toString();
  }

  // Adds a new quest.
  void addQuest(Quest quest) {
    if (getQuest(quest.id) != null) return;

    _quests.add(quest);
    notifyListeners();
  }

  // Updates an existing active quest using its ID.
  void editQuest(Quest quest) {
    final index = _quests.indexWhere((item) => item.id == quest.id);

    if (index == -1 || _quests[index].isDone) return;

    _quests[index] = quest;
    notifyListeners();
  }

  // Retrieves a quest by its ID.
  Quest? getQuest(String questId) {
    for (final quest in _quests) {
      if (quest.id == questId) return quest;
    }

    return null;
  }

  // Deletes a quest using its ID.
  void deleteQuest(String questId) {
    final index = _quests.indexWhere((quest) => quest.id == questId);

    if (index == -1) return;

    final quest = _quests.removeAt(index);

    // Updates the completed quest count when necessary.
    if (quest.isDone) {
      _completedQuestCount--;
    }

    notifyListeners();
  }

  // Checks whether a quest has a valid Skill EXP allocation.
  bool hasValidSkillExpAllocation(Quest quest) {
    // Prevents duplicate skill IDs.
    if (quest.skillIds.toSet().length != quest.skillIds.length) {
      return false;
    }

    // Ensures all allocations belong to associated skills.
    if (quest.skillExpAllocations.keys
        .toSet()
        .difference(quest.skillIds.toSet())
        .isNotEmpty) {
      return false;
    }

    // Ensures every associated skill has an allocation.
    if (quest.skillExpAllocations.length != quest.skillIds.length) {
      return false;
    }

    // Ensures the Skill EXP budget is valid.
    if (quest.skillExpReward < 0 ||
        quest.skillExpAllocations.values.any((amount) => amount < 0)) {
      return false;
    }

    // Ensures all allocated EXP adds up to the budget.
    final totalAllocated = quest.skillExpAllocations.values.fold<int>(
      0,
      (total, amount) => total + amount,
    );

    if (totalAllocated != quest.skillExpReward) return false;

    // Ensures all associated skills still exist.
    final skills = ref.read(skillProvider);

    for (final skillId in quest.skillIds) {
      if (skills.getSkill(skillId) == null) return false;
    }

    return true;
  }

  // Marks a quest as completed and awards its rewards.
  bool markQuestComplete(String questId) {
    final index = _quests.indexWhere((quest) => quest.id == questId);

    if (index == -1) return false;

    final quest = _quests[index];

    // Prevents the same quest from being completed more than once.
    if (quest.isDone) return false;

    // Prevents invalid EXP allocations from being awarded.
    if (quest.playerExpReward < 0 || !hasValidSkillExpAllocation(quest)) {
      return false;
    }

    // Updates the quest with its completion timestamp.
    _quests[index] = Quest(
      id: quest.id,
      title: quest.title,
      description: quest.description,
      difficulty: quest.difficulty,
      playerExpReward: quest.playerExpReward,
      skillExpReward: quest.skillExpReward,
      skillIds: quest.skillIds,
      skillExpAllocations: quest.skillExpAllocations,
      deadline: quest.deadline,
      completedAt: DateTime.now(),
    );

    // Awards EXP to the overall player progression.
    ref.read(playerProvider).addExp(quest.playerExpReward);

    // Awards the allocated EXP to each associated skill.
    final skills = ref.read(skillProvider);

    for (final allocation in quest.skillExpAllocations.entries) {
      if (allocation.value > 0) {
        skills.addSkillExp(
          allocation.key,
          allocation.value,
          awardPlayerExp: false,
        );
      }
    }

    // Updates the completed quest count.
    _completedQuestCount++;

    notifyListeners();
    return true;
  }
}

// Provides shared access to quest state throughout the app.
final questProvider = ChangeNotifierProvider<QuestNotifier>(
  (ref) => QuestNotifier(ref),
);
