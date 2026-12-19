import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/providers/skill_activity_provider.dart';
import 'package:ikigai/widgets/app_card.dart';
import 'package:ikigai/widgets/app_progress_bar.dart';

class SkillDetailScreen extends ConsumerWidget {
  final String skillId;

  const SkillDetailScreen({super.key, required this.skillId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Retrieves the selected skill.
    final skill = ref.watch(
      skillProvider.select((notifier) => notifier.getSkill(skillId)),
    );

    // Retrieves the skill's current and longest streaks.
    final streak = ref.watch(
      skillActivityProvider.select(
        (notifier) => notifier.getSkillStreak(skillId),
      ),
    );

    // Retrieves activities belonging to this skill.
    final activities = ref.watch(
      skillActivityProvider.select(
        (notifier) => notifier.getActivitiesForSkill(skillId),
      ),
    );

    if (skill == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Skill')),
        body: const Center(child: Text('This skill could not be found.')),
      );
    }

    // Calculates the remaining EXP required for the next level.
    final remainingExp = skill.expToNextLevel - skill.exp;

    return Scaffold(
      appBar: AppBar(title: const Text('Skill details')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Skill name and category.
                Text(
                  skill.name,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  skill.category.displayName,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),

                if (skill.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    skill.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],

                const SizedBox(height: 24),

                // Skill progression.
                Text(
                  'Progression',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Level ${skill.level}',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${skill.exp} / ${skill.expToNextLevel} EXP',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      AppProgressBar(value: skill.levelProgress),

                      const SizedBox(height: 8),

                      Text(
                        '$remainingExp EXP to next level',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Skill activity streaks.
                Text(
                  'Activity streaks',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildStreakStat(
                          context,
                          title: 'Current streak',
                          value: streak.currentStreak,
                          icon: Icons.local_fire_department,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStreakStat(
                          context,
                          title: 'Longest streak',
                          value: streak.longestStreak,
                          icon: Icons.emoji_events_outlined,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Activities belonging to this skill.
                Text(
                  'Activities',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                if (activities.isEmpty)
                  AppCard(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No activities yet.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                  )
                else
                  ...activities.map(
                    (activity) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activity.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  if (activity.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      activity.description,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '+${activity.expReward} EXP',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Builds a statistic displaying a streak value.
  Widget _buildStreakStat(
    BuildContext context, {
    required String title,
    required int value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 26, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          '$value ${value == 1 ? 'day' : 'days'}',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
