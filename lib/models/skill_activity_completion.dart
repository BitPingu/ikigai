class SkillActivityCompletion {
  final String id;
  final String activityId;
  final String skillId;
  final String activityTitle;
  final DateTime completedAt;
  final int expEarned;

  const SkillActivityCompletion({
    required this.id,
    required this.activityId,
    required this.skillId,
    required this.activityTitle,
    required this.completedAt,
    required this.expEarned,
  });
}
