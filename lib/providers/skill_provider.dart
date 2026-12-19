import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/player_provider.dart';

class SkillNotifier extends ChangeNotifier {
  // Provides access to other application providers.
  final Ref ref;

  SkillNotifier(this.ref);

  // Stores the user's skills.
  final List<Skill> _skills = [
    const Skill(
      id: '0',
      name: 'Fitness',
      description: 'Build strength, endurance, and physical health.',
      category: SkillCategory.physical,
    ),
    const Skill(
      id: '1',
      name: 'Programming',
      description: 'Improve software development and problem-solving skills.',
      category: SkillCategory.intellectual,
    ),
    const Skill(
      id: '2',
      name: 'Guitar',
      description: 'Develop musical ability through regular practice.',
      category: SkillCategory.creative,
    ),
    const Skill(
      id: '3',
      name: 'Communication',
      description: 'Improve communication and interpersonal skills.',
      category: SkillCategory.social,
    ),
    const Skill(
      id: '4',
      name: 'Mindfulness',
      description: 'Develop self-awareness and mental well-being.',
      category: SkillCategory.personal,
    ),
  ];

  // Provides read-only access to the current skills.
  List<Skill> get skills => List<Skill>.unmodifiable(_skills);

  // Generates unique IDs for newly created skills.
  int _nextSkillId = 5;

  String generateSkillId() {
    return (_nextSkillId++).toString();
  }

  // Adds a new skill.
  void addSkill(Skill skill) {
    _skills.add(skill);
    notifyListeners();
  }

  // Updates an existing skill using its ID.
  void editSkill(Skill skill) {
    final index = _skills.indexWhere((item) => item.id == skill.id);

    if (index == -1) return;

    _skills[index] = skill;
    notifyListeners();
  }

  // Retrieves a skill by its ID.
  Skill? getSkill(String skillId) {
    for (final skill in _skills) {
      if (skill.id == skillId) return skill;
    }

    return null;
  }

  // Awards EXP to a skill and handles level-ups.
  void addSkillExp(String skillId, int amount, {bool awardPlayerExp = true}) {
    if (amount <= 0) return;

    final index = _skills.indexWhere((skill) => skill.id == skillId);

    if (index == -1) return;

    final skill = _skills[index];

    int remainingExp = skill.exp + amount;
    int currentLevel = skill.level;

    // Continue leveling up while enough EXP is available.
    while (remainingExp >= currentLevel * 100) {
      remainingExp -= currentLevel * 100;
      currentLevel++;
    }

    // Updates the skill while preserving its other information.
    _skills[index] = Skill(
      id: skill.id,
      name: skill.name,
      description: skill.description,
      category: skill.category,
      exp: remainingExp,
      level: currentLevel,
    );

    // Awards overall EXP to the player when requested.
    if (awardPlayerExp) {
      ref.read(playerProvider).addExp(amount);
    }

    notifyListeners();
  }

  // Deletes a skill using its ID.
  void deleteSkill(String skillId) {
    final index = _skills.indexWhere((skill) => skill.id == skillId);

    if (index == -1) return;

    _skills.removeAt(index);
    notifyListeners();
  }
}

// Provides shared access to skill state throughout the app.
final skillProvider = ChangeNotifierProvider<SkillNotifier>(
  (ref) => SkillNotifier(ref),
);
