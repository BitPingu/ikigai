import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/player_provider.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/skill_activity_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/providers/scroll_to_top_provider.dart';
import 'package:ikigai/widgets/app_card.dart';
import 'package:ikigai/widgets/app_progress_bar.dart';

class CharacterScreen extends ConsumerStatefulWidget {
  const CharacterScreen({super.key});

  @override
  ConsumerState<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends ConsumerState<CharacterScreen> {
  // Controls whether the complete skill list is displayed.
  bool _showAllSkills = false;

  // Controls the main screen's scroll position.
  final ScrollController _scrollController = ScrollController();
  late final ScrollToTopController _scrollToTopController;

  @override
  void initState() {
    super.initState();

    // Registers the Character screen's scroll controller.
    _scrollToTopController = ref.read(scrollToTopProvider);
    _scrollToTopController.register(3, _scrollController);
  }

  @override
  void dispose() {
    // Unregisters the Character screen's scroll controller.
    _scrollToTopController.unregister(3, _scrollController);

    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Read the player's current progression.
    final player = ref.watch(
      playerProvider.select((notifier) => notifier.player),
    );

    final expToNextLevel = ref.watch(
      playerProvider.select((notifier) => notifier.expToNextLevel),
    );

    final levelProgress = ref.watch(
      playerProvider.select((notifier) => notifier.levelProgress),
    );

    // Read the player's current and longest streaks.
    final playerStreak = ref.watch(
      skillActivityProvider.select((notifier) => notifier.getPlayerStreak()),
    );

    // Read the player's skills and completed quest count.
    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    final completedQuestCount = ref.watch(
      questProvider.select((notifier) => notifier.completedQuestCount),
    );

    // Calculate the remaining EXP required for the next level.
    final remainingExp = expToNextLevel - player.exp;

    // Display only the first three skills unless expanded.
    final displayedSkills = _showAllSkills ? skills : skills.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // Expandable screen header.
            SliverAppBar(
              pinned: true,
              expandedHeight: 100,
              toolbarHeight: 56,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              automaticallyImplyLeading: false,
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
                            'Your profile',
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
                              'Your character and overall progression.',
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

            // Profile content.
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Character profile.
                    AppCard(
                      child: Column(
                        children: [
                          // Character portrait and details.
                          Row(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.person,
                                  size: 42,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSecondaryContainer,
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Character name and level.
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Gavin',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),

                                    const SizedBox(height: 4),

                                    Text(
                                      'Level ${player.level} Adventurer',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // Experience progress.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${player.exp} / $expToNextLevel EXP',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '$remainingExp EXP to next level',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          AppProgressBar(value: levelProgress),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Activity statistics section heading.
                    Text(
                      'Activity statistics',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Player activity and progression statistics.
                    AppCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildStat(
                                  context,
                                  title: 'Current streak',
                                  value: '${playerStreak.currentStreak} days',
                                  icon: Icons.local_fire_department,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildStat(
                                  context,
                                  title: 'Longest streak',
                                  value: '${playerStreak.longestStreak} days',
                                  icon: Icons.emoji_events_outlined,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              Expanded(
                                child: _buildStat(
                                  context,
                                  title: 'Total EXP earned',
                                  value: '${player.totalExpEarned}',
                                  icon: Icons.bolt_outlined,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildStat(
                                  context,
                                  title: 'Quests completed',
                                  value: '$completedQuestCount',
                                  icon: Icons.flag_outlined,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Skills section heading.
                    Text(
                      'Skills',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Player skill progression.
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: skills.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: Text(
                                  'No skills added yet.',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                for (
                                  int i = 0;
                                  i < displayedSkills.length;
                                  i++
                                ) ...[
                                  _buildSkillRow(context, displayedSkills[i]),
                                  if (i < displayedSkills.length - 1)
                                    const Divider(
                                      height: 1,
                                      thickness: 0.5,
                                      color: Color(0xFFEAE6DB),
                                    ),
                                ],
                              ],
                            ),
                    ),

                    // Show all skills or collapse the list.
                    if (skills.length > 3) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _showAllSkills = !_showAllSkills;
                            });
                          },
                          icon: Icon(
                            _showAllSkills
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                          label: Text(
                            _showAllSkills ? 'Show less' : 'Show all skills',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Builds a statistic displaying a value and icon.
  Widget _buildStat(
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

  // Builds a row displaying an individual skill and its progression.
  Widget _buildSkillRow(BuildContext context, Skill skill) {
    final expToNextLevel = skill.expToNextLevel;
    final progress = skill.levelProgress.clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getCategoryIcon(skill.category),
                size: 22,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skill.name,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      skill.category.displayName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Lv. ${skill.level}',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${skill.exp} / $expToNextLevel EXP',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '${(progress * 100).round()}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),

          const SizedBox(height: 6),

          AppProgressBar(value: progress),
        ],
      ),
    );
  }

  // Returns an icon representing a skill category.
  IconData _getCategoryIcon(SkillCategory category) {
    switch (category) {
      case SkillCategory.physical:
        return Icons.fitness_center;
      case SkillCategory.intellectual:
        return Icons.psychology_outlined;
      case SkillCategory.creative:
        return Icons.palette_outlined;
      case SkillCategory.social:
        return Icons.people_outline;
      case SkillCategory.personal:
        return Icons.self_improvement;
    }
  }
}
