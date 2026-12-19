enum SkillCategory { physical, intellectual, creative, social, personal }

// Provides display names for skill categories.
extension SkillCategoryExtension on SkillCategory {
  String get displayName {
    switch (this) {
      case SkillCategory.physical:
        return 'Physical';
      case SkillCategory.intellectual:
        return 'Intellectual';
      case SkillCategory.creative:
        return 'Creative';
      case SkillCategory.social:
        return 'Social';
      case SkillCategory.personal:
        return 'Personal';
    }
  }
}

class Skill {
  final String id;
  final String name;
  final String description;
  final SkillCategory category;
  final int exp;
  final int level;

  const Skill({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.exp = 0,
    this.level = 1,
  });

  // Calculates the EXP required to reach the next level.
  int get expToNextLevel => level * 100;

  // Calculates progress toward the next level.
  double get levelProgress => expToNextLevel == 0 ? 0 : exp / expToNextLevel;
}
