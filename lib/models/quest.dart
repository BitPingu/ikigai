enum QuestDifficulty { easy, medium, hard, epic }

// Provides display names and default EXP rewards for quest difficulties.
extension QuestDifficultyExtension on QuestDifficulty {
  String get displayName {
    switch (this) {
      case QuestDifficulty.easy:
        return 'Easy';
      case QuestDifficulty.medium:
        return 'Medium';
      case QuestDifficulty.hard:
        return 'Hard';
      case QuestDifficulty.epic:
        return 'Epic';
    }
  }

  int get defaultPlayerExp {
    switch (this) {
      case QuestDifficulty.easy:
        return 50;
      case QuestDifficulty.medium:
        return 100;
      case QuestDifficulty.hard:
        return 200;
      case QuestDifficulty.epic:
        return 400;
    }
  }

  int get defaultSkillExp {
    switch (this) {
      case QuestDifficulty.easy:
        return 25;
      case QuestDifficulty.medium:
        return 50;
      case QuestDifficulty.hard:
        return 100;
      case QuestDifficulty.epic:
        return 200;
    }
  }
}

class Quest {
  final String id;
  final String title;
  final String description;
  final QuestDifficulty difficulty;
  final int playerExpReward;
  final int skillExpReward;
  final List<String> skillIds;
  final Map<String, int> skillExpAllocations;
  final DateTime? deadline;
  final DateTime? completedAt;

  const Quest({
    required this.id,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.playerExpReward,
    required this.skillExpReward,
    this.skillIds = const [],
    this.skillExpAllocations = const {},
    this.deadline,
    this.completedAt,
  });

  // Checks whether the quest has been completed.
  bool get isDone => completedAt != null;
}
