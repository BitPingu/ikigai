import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/providers/date_provider.dart';
import 'package:ikigai/providers/skill_activity_provider.dart';
import 'package:ikigai/providers/scroll_to_top_provider.dart';
import 'package:ikigai/widgets/app_card.dart';
import 'package:ikigai/widgets/app_progress_bar.dart';

class SkillsScreen extends ConsumerStatefulWidget {
  const SkillsScreen({super.key});

  @override
  ConsumerState<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends ConsumerState<SkillsScreen> {
  SkillCategory? _selectedCategory;
  final ScrollController _scrollController = ScrollController();
  late final ScrollToTopController _scrollToTopController;

  @override
  void initState() {
    super.initState();

    // Registers the Skills screen's scroll controller.
    _scrollToTopController = ref.read(scrollToTopProvider);
    _scrollToTopController.register(1, _scrollController);
  }

  @override
  void dispose() {
    // Unregisters the Skills screen's scroll controller.
    _scrollToTopController.unregister(1, _scrollController);

    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Reads the user's current skills.
    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    // Reads the current date and skill activity data.
    final currentDate = ref.watch(
      dateProvider.select((notifier) => notifier.currentDate),
    );
    final activityNotifier = ref.watch(skillActivityProvider);
    final todayCompletions = activityNotifier.getCompletionsForDate(
      currentDate,
    );

    // Finds skills with activities explicitly scheduled for today.
    final todayFocusSkills =
        skills
            .map((skill) {
              final activities = activityNotifier
                  .getActivitiesForSkill(skill.id)
                  .where(
                    (activity) =>
                        activity.scheduledDays.contains(currentDate.weekday),
                  )
                  .toList();

              final completedCount = activities.where((activity) {
                return todayCompletions.any(
                  (completion) => completion.activityId == activity.id,
                );
              }).length;

              return (
                skill: skill,
                activityCount: activities.length,
                completedCount: completedCount,
              );
            })
            .where((entry) => entry.activityCount > 0)
            .toList()
          ..sort((a, b) {
            // Prioritizes skills with unfinished activities.
            final aCompleted = a.completedCount == a.activityCount;
            final bCompleted = b.completedCount == b.activityCount;

            return aCompleted == bCompleted ? 0 : (aCompleted ? 1 : -1);
          });

    // Filters skills by the selected category.
    final filteredSkills = skills.where((skill) {
      return _selectedCategory == null || skill.category == _selectedCategory;
    }).toList();

    // Determines each skill's activity availability for today.
    final skillStatuses = {
      for (final skill in skills)
        skill.id: () {
          final activities = activityNotifier.getActivitiesForSkill(skill.id);

          if (activities.isEmpty) {
            return '';
          }

          if (activities.any(
            (activity) => activity.scheduledDays.contains(currentDate.weekday),
          )) {
            return 'Scheduled today';
          }

          return 'Available';
        }(),
    };

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: false,
              automaticallyImplyLeading: false,
              expandedHeight: 100,
              toolbarHeight: 56,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: FilledButton.icon(
                    onPressed: _showAddSkillDialog,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Skill'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                ),
              ],
              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  const expandedHeight = 100.0;
                  const toolbarHeight = 56.0;

                  final collapseProgress =
                      ((expandedHeight - constraints.maxHeight) /
                              (expandedHeight - toolbarHeight))
                          .clamp(0.0, 1.0);

                  final titleFontSize = 24.0 - (4.0 * collapseProgress);
                  final topSpacing = 4.0 * (1 - collapseProgress);

                  return ClipRect(
                    child: Stack(
                      children: [
                        // Keep the title aligned with the toolbar.
                        Positioned(
                          left: 20,
                          top: topSpacing + (toolbarHeight - titleFontSize) / 2,
                          child: Text(
                            'Skills',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: titleFontSize,
                                  height: 1,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),

                        // Fade the subtitle away as the app bar collapses.
                        Positioned(
                          left: 20,
                          right: 20,
                          top: 60 - (collapseProgress * 8),
                          child: Opacity(
                            opacity: 1 - collapseProgress,
                            child: Text(
                              'Develop your abilities and track your progress.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Remaining scrollable screen content.
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Displays skills with activities scheduled for today.
                    Text(
                      "Today's focus",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Activities scheduled for today.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (todayFocusSkills.isEmpty)
                      AppCard(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'No activities scheduled for today.',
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
                      ...todayFocusSkills.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildSkillCard(
                            context,
                            entry.skill,
                            'Scheduled today',
                            activityCount: entry.activityCount,
                            completedCount: entry.completedCount,
                          ),
                        ),
                      ),

                    const SizedBox(height: 12),

                    // Displays the user's complete skill collection.
                    Text(
                      'All skills',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Category filters.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildCategoryFilter(label: 'All', category: null),
                          ...SkillCategory.values.map(
                            (category) => _buildCategoryFilter(
                              label: category.displayName,
                              category: category,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Displays the matching skills or an empty state.
                    if (filteredSkills.isEmpty)
                      _buildEmptyState(context, skills.isEmpty)
                    else
                      ...filteredSkills.map(
                        (skill) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildSkillCard(
                            context,
                            skill,
                            skillStatuses[skill.id]!,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Builds a selectable skill category filter.
  Widget _buildCategoryFilter({
    required String label,
    required SkillCategory? category,
  }) {
    final isSelected = _selectedCategory == category;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            _selectedCategory = category;
          });
        },
        selectedColor: colorScheme.secondaryContainer,
        labelStyle: TextStyle(
          color: isSelected
              ? colorScheme.onSecondaryContainer
              : colorScheme.onSurface,
        ),
        showCheckmark: false,
      ),
    );
  }

  // Builds a card displaying a skill's progression and activity status.
  Widget _buildSkillCard(
    BuildContext context,
    Skill skill,
    String status, {
    int? activityCount,
    int? completedCount,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final remainingExp = skill.expToNextLevel - skill.exp;
    final isTodayFocus = activityCount != null && completedCount != null;
    final isComplete = isTodayFocus && completedCount == activityCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final scheduledColor = isDark
        ? Colors.green.shade300
        : Colors.green.shade800;

    final statusColor = switch (status) {
      'Scheduled today' => Colors.green.withValues(alpha: 0.10),
      'Available' => Colors.amber.withValues(alpha: 0.10),
      _ => colorScheme.surfaceContainerHighest,
    };

    final statusTextColor = switch (status) {
      'Scheduled today' => scheduledColor,
      'Available' => isDark ? Colors.amber.shade300 : Colors.amber.shade800,
      _ => colorScheme.onSurfaceVariant,
    };

    return AppCard(
      onTap: () => context.push('/skills/${skill.id}'),
      border: status == 'Scheduled today'
          ? BorderSide(color: scheduledColor.withValues(alpha: 0.35))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Activity availability status.
          if (status.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: status == 'Scheduled today'
                        ? scheduledColor.withValues(alpha: 0.35)
                        : Colors.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  status,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: statusTextColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],

          // Skill name and category.
          Row(
            children: [
              Expanded(
                child: Text(
                  skill.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  skill.category.displayName,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          if (skill.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              skill.description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Skill level and experience progress.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Level ${skill.level}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${skill.exp} / ${skill.expToNextLevel} EXP',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),

          const SizedBox(height: 8),

          AppProgressBar(value: skill.levelProgress),

          const SizedBox(height: 6),

          Text(
            '$remainingExp EXP to next level',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),

          // Displays today's activity completion when applicable.
          if (isTodayFocus) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  isComplete ? Icons.check_circle : Icons.circle_outlined,
                  size: 16,
                  color: isComplete
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isComplete ? 'All activities completed' : 'View activities',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  '$completedCount / $activityCount completed',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isComplete
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Displays a message when no skills match the current filter.
  Widget _buildEmptyState(BuildContext context, bool hasSkills) {
    return AppCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(
                hasSkills ? Icons.search_off : Icons.auto_awesome,
                size: 40,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                hasSkills ? 'No skills in this category' : 'No skills yet',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                hasSkills
                    ? 'Try selecting a different category.'
                    : 'Add your first skill to start progressing.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Opens a dialog for creating a new skill.
  Future<void> _showAddSkillDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => const _AddSkillDialog(),
    );
  }
}

// Dialog for creating a new skill.
class _AddSkillDialog extends ConsumerStatefulWidget {
  const _AddSkillDialog();

  @override
  ConsumerState<_AddSkillDialog> createState() => _AddSkillDialogState();
}

class _AddSkillDialogState extends ConsumerState<_AddSkillDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  SkillCategory _selectedCategory = SkillCategory.physical;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add skill'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Skill name',
                hintText: 'e.g. Programming',
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'What do you want to improve?',
              ),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<SkillCategory>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(labelText: 'Category'),
              items: SkillCategory.values.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category.displayName),
                );
              }).toList(),
              onChanged: (category) {
                if (category == null) return;

                setState(() {
                  _selectedCategory = category;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim();

            if (name.isEmpty) return;

            // Creates the skill using the provider's ID generator.
            final skillProviderNotifier = ref.read(skillProvider);

            skillProviderNotifier.addSkill(
              Skill(
                id: skillProviderNotifier.generateSkillId(),
                name: name,
                description: _descriptionController.text.trim(),
                category: _selectedCategory,
              ),
            );

            Navigator.pop(context);
          },
          child: const Text('Add skill'),
        ),
      ],
    );
  }
}
