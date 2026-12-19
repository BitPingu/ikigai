class SkillActivity {
  final String id;
  final String skillId;
  final String title;
  final String description;
  final int expReward;
  final List<int> scheduledDays;

  const SkillActivity({
    required this.id,
    required this.skillId,
    required this.title,
    this.description = '',
    this.expReward = 10,
    this.scheduledDays = const [],
  });
}
