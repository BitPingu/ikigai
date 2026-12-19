import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:ikigai/models/skill.dart';
import 'package:ikigai/models/skill_activity.dart';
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

    // Retrieves activities completed today.
    final completedActivities = ref.watch(
      skillActivityProvider.select(
        (notifier) => notifier.getCompletionsForDate(notifier.currentDate),
      ),
    );

    // Retrieves completion history for this skill, newest first.
    final activityHistory = ref.watch(
      skillActivityProvider.select(
        (notifier) =>
            notifier.getCompletionsForSkill(skillId).toList()
              ..sort((a, b) => b.completedAt.compareTo(a.completedAt)),
      ),
    );

    final totalSessions = activityHistory.length;

    final totalExpEarned = activityHistory.fold<int>(
      0,
      (total, completion) => total + completion.expEarned,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Activities',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton.filled(
                      onPressed: () => _showActivityDialog(context, ref),
                      icon: const Icon(Icons.add),
                      tooltip: 'Add activity',
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (activities.isEmpty)
                  AppCard(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No activities yet. Add one to start progressing.',
                          textAlign: TextAlign.center,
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
                  ...activities.map((activity) {
                    // Checks whether this activity has been completed today.
                    final isCompleted = completedActivities.any(
                      (completion) => completion.activityId == activity.id,
                    );

                    final isScheduled = ref
                        .read(skillActivityProvider)
                        .isActivityScheduledToday(activity.id);

                    return Padding(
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
                                  const SizedBox(height: 6),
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
                                  const SizedBox(height: 4),
                                  Text(
                                    activity.scheduledDays.isEmpty
                                        ? 'Every day'
                                        : [
                                                'Mon',
                                                'Tue',
                                                'Wed',
                                                'Thu',
                                                'Fri',
                                                'Sat',
                                                'Sun',
                                              ]
                                              .asMap()
                                              .entries
                                              .where(
                                                (entry) => activity
                                                    .scheduledDays
                                                    .contains(entry.key + 1),
                                              )
                                              .map((entry) => entry.value)
                                              .join(', '),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Activity completion status.
                            if (isCompleted)
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 18,
                                  ),
                                  SizedBox(width: 4),
                                  Text('Completed'),
                                ],
                              )
                            else
                              FilledButton(
                                onPressed: isScheduled
                                    ? () {
                                        // Records completion and awards EXP.
                                        ref
                                            .read(skillActivityProvider)
                                            .completeActivity(activity.id);
                                      }
                                    : null,
                                child: Text(
                                  isScheduled ? 'Complete' : 'Not scheduled',
                                ),
                              ),

                            // Activity management options.
                            PopupMenuButton<String>(
                              tooltip: 'Activity options',
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showActivityDialog(
                                    context,
                                    ref,
                                    activity: activity,
                                  );
                                } else if (value == 'delete') {
                                  _confirmDeleteActivity(
                                    context,
                                    ref,
                                    activity,
                                  );
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined),
                                      SizedBox(width: 8),
                                      Text('Edit'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline),
                                      SizedBox(width: 8),
                                      Text('Delete'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 12),

                // Displays the activity completion history.
                Text(
                  'Activity History',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                // Activity completion summary.
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildHistoryStat(
                          context,
                          title: 'Total sessions',
                          value: totalSessions.toString(),
                          icon: Icons.check_circle_outline,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildHistoryStat(
                          context,
                          title: 'Total EXP earned',
                          value: totalExpEarned.toString(),
                          icon: Icons.bolt,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                if (activityHistory.isEmpty)
                  AppCard(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No completed activities yet. Your sessions will appear here.',
                          textAlign: TextAlign.center,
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
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ...activityHistory.asMap().entries.map((entry) {
                          final index = entry.key;
                          final completion = entry.value;

                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index == activityHistory.length - 1
                                  ? 0
                                  : 16,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        completion.activityTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat.yMMMd().add_jm().format(
                                          completion.completedAt,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '+${completion.expEarned} EXP',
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
                          );
                        }),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Opens a dialog for creating or editing an activity.
  Future<void> _showActivityDialog(
    BuildContext context,
    WidgetRef ref, {
    SkillActivity? activity,
  }) async {
    final isEditing = activity != null;

    final titleController = TextEditingController(text: activity?.title ?? '');
    final descriptionController = TextEditingController(
      text: activity?.description ?? '',
    );
    final expController = TextEditingController(
      text: (activity?.expReward ?? 10).toString(),
    );
    final selectedDays = <int>{...?activity?.scheduledDays};

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit activity' : 'Add activity'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Activity title',
                        hintText: 'e.g. Practice LeetCode',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'What will you work on?',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: expController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'EXP reward',
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Schedule',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final day in [
                          'Mon',
                          'Tue',
                          'Wed',
                          'Thu',
                          'Fri',
                          'Sat',
                          'Sun',
                        ])
                          FilterChip(
                            label: Text(day),
                            selected: selectedDays.contains(
                              [
                                    'Mon',
                                    'Tue',
                                    'Wed',
                                    'Thu',
                                    'Fri',
                                    'Sat',
                                    'Sun',
                                  ].indexOf(day) +
                                  1,
                            ),
                            onSelected: (selected) {
                              final dayNumber =
                                  [
                                    'Mon',
                                    'Tue',
                                    'Wed',
                                    'Thu',
                                    'Fri',
                                    'Sat',
                                    'Sun',
                                  ].indexOf(day) +
                                  1;

                              setDialogState(() {
                                if (selected) {
                                  selectedDays.add(dayNumber);
                                } else {
                                  selectedDays.remove(dayNumber);
                                }
                              });
                            },
                            showCheckmark: false,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Leave the schedule empty for an activity you can complete any day.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    final expReward = int.tryParse(expController.text.trim());

                    if (title.isEmpty || expReward == null || expReward <= 0) {
                      return;
                    }

                    // Creates or updates the activity.
                    final activityProvider = ref.read(skillActivityProvider);

                    if (isEditing) {
                      activityProvider.editActivity(
                        SkillActivity(
                          id: activity.id,
                          skillId: activity.skillId,
                          title: title,
                          description: descriptionController.text.trim(),
                          expReward: expReward,
                          scheduledDays: selectedDays.toList()..sort(),
                        ),
                      );
                    } else {
                      activityProvider.addActivity(
                        SkillActivity(
                          id: activityProvider.generateActivityId(),
                          skillId: skillId,
                          title: title,
                          description: descriptionController.text.trim(),
                          expReward: expReward,
                          scheduledDays: selectedDays.toList()..sort(),
                        ),
                      );
                    }

                    Navigator.pop(dialogContext);
                  },
                  child: Text(isEditing ? 'Save changes' : 'Add activity'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Asks for confirmation before deleting an activity.
  Future<void> _confirmDeleteActivity(
    BuildContext context,
    WidgetRef ref,
    SkillActivity activity,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete activity?'),
          content: Text(
            'Are you sure you want to delete "${activity.title}"? '
            'Its completion history will be preserved.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      // Deletes the activity while preserving its completion history.
      ref.read(skillActivityProvider).deleteActivity(activity.id);
    }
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

  // Builds a statistic displaying activity history totals.
  Widget _buildHistoryStat(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 26, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          value,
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
