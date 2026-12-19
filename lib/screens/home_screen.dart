import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:flutter/foundation.dart';
import 'package:ikigai/providers/date_provider.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/player_provider.dart';
import 'package:ikigai/providers/skill_activity_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/providers/scroll_to_top_provider.dart';
import 'package:ikigai/widgets/app_card.dart';
import 'package:ikigai/widgets/app_progress_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final String greeting;
  final ScrollController _scrollController = ScrollController();
  late final ScrollToTopController _scrollToTopController;

  @override
  void initState() {
    super.initState();

    // Registers the Home screen's scroll controller.
    _scrollToTopController = ref.read(scrollToTopProvider);
    _scrollToTopController.register(0, _scrollController);

    // Determines the greeting based on the current time.
    final now = DateTime.now();
    final hour = now.hour;

    if (hour >= 5 && hour < 12) {
      greeting = 'morning';
    } else if (hour >= 12 && hour < 17) {
      greeting = 'afternoon';
    } else if (hour >= 17 && hour < 22) {
      greeting = 'evening';
    } else {
      greeting = 'night';
    }
  }

  @override
  void dispose() {
    // Unregisters the Home screen's scroll controller.
    _scrollToTopController.unregister(0, _scrollController);

    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Retrieves the current simulated date.
    final currentDate = ref.watch(
      dateProvider.select((notifier) => notifier.currentDate),
    );

    // Checks whether the simulated date differs from the actual date.
    final actualDate = DateTime.now();
    final isSimulatedDate =
        currentDate.year != actualDate.year ||
        currentDate.month != actualDate.month ||
        currentDate.day != actualDate.day;

    // Provides access to the player's progression.
    final player = ref.watch(
      playerProvider.select((notifier) => notifier.player),
    );

    // Calculates the EXP required to reach the next level.
    final expToNextLevel = ref.watch(
      playerProvider.select((notifier) => notifier.expToNextLevel),
    );

    // Calculates the player's progress toward the next level.
    final levelProgress = ref.watch(
      playerProvider.select((notifier) => notifier.levelProgress),
    );

    // Retrieves the player's current activity streak.
    final playerStreak = ref.watch(
      skillActivityProvider.select((notifier) => notifier.getPlayerStreak()),
    );

    // Provides access to quest progress.
    final completedQuestCount = ref.watch(
      questProvider.select((notifier) => notifier.completedQuestCount),
    );

    final totalQuestCount = ref.watch(
      questProvider.select((notifier) => notifier.totalQuestCount),
    );

    // Retrieves the player's current quests.
    final quests = ref.watch(
      questProvider.select((notifier) => notifier.quests),
    );

    // Retrieves the player's available skills.
    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    // Retrieves activities and identifies skills scheduled for today.
    final activityNotifier = ref.watch(skillActivityProvider);

    final scheduledSkills = skills
        .map((skill) {
          final scheduledActivityCount = activityNotifier
              .getActivitiesForSkill(skill.id)
              .where(
                (activity) =>
                    activity.scheduledDays.contains(currentDate.weekday),
              )
              .length;

          return (skill: skill, activityCount: scheduledActivityCount);
        })
        .where((entry) => entry.activityCount > 0)
        .toList();

    // Retrieves up to three skills scheduled for today.
    final displayedSkills = scheduledSkills.take(3).toList();

    // Retrieves up to three active quests for the dashboard.
    final activeQuests = quests
        .where((quest) => !quest.isDone)
        .take(3)
        .toList();

    // Calculates progress toward completing quests.
    final progress = totalQuestCount == 0
        ? 0.0
        : (completedQuestCount / totalQuestCount).clamp(0.0, 1.0);

    const expandedHeight = 100.0;
    const toolbarHeight = 56.0;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: expandedHeight,
              toolbarHeight: toolbarHeight,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              automaticallyImplyLeading: false,

              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  final collapseProgress =
                      ((expandedHeight - constraints.maxHeight) /
                              (expandedHeight - toolbarHeight))
                          .clamp(0.0, 1.0);

                  final titleFontSize = 24.0 - (4.0 * collapseProgress);
                  final topSpacing = 4.0 * (1 - collapseProgress);

                  return ClipRect(
                    child: Stack(
                      children: [
                        // Keep the greeting aligned with the toolbar.
                        Positioned(
                          left: 20,
                          top: topSpacing + (toolbarHeight - titleFontSize) / 2,
                          child: Text(
                            'Good $greeting, Gavin!',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: titleFontSize,
                                  height: 1,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),

                        // Move the date to the trailing side as the app bar collapses.
                        Positioned(
                          left: 20,
                          right: 20,
                          top: 60 - (collapseProgress * 38),
                          child: Align(
                            alignment: Alignment(collapseProgress * 2 - 1, 0),
                            child: Text(
                              collapseProgress < 0.5
                                  ? 'Today is ${DateFormat.MMMMEEEEd().format(currentDate)}'
                                  : DateFormat.MMMd().format(currentDate),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: collapseProgress >= 0.5
                                        ? FontWeight.w600
                                        : FontWeight.normal,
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

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Displays date simulation controls during development.
                    if (kDebugMode) ...[
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.science_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Date Testing',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const Spacer(),
                                if (isSimulatedDate)
                                  Text(
                                    'TEST MODE',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Simulated date: ${DateFormat.yMMMMd().format(currentDate)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      ref.read(dateProvider).nextDay();
                                    },
                                    icon: const Icon(Icons.fast_forward),
                                    label: const Text('Next Day'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      ref.read(dateProvider).resetDate();
                                    },
                                    icon: const Icon(Icons.restart_alt),
                                    label: const Text('Reset Date'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Displays the player's progression.
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      onTap: () => context.push('/character'),
                      child: Row(
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(18),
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'LEVEL ${player.level}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.2,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                          ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'View profile',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        Icon(
                                          Icons.chevron_right,
                                          size: 18,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Adventurer',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${player.exp} / $expToNextLevel EXP',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 8),
                                AppProgressBar(value: levelProgress),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.local_fire_department,
                                      size: 18,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${playerStreak.currentStreak} day streak',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Displays the player's skills.
                    Text(
                      'Your skills',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    AppCard(
                      padding: const EdgeInsets.all(16),
                      onTap: () => context.push('/skills'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${scheduledSkills.length} ${scheduledSkills.length == 1 ? 'skill' : 'skills'} to work on today',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    'View all',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          if (skills.isEmpty)
                            Text(
                              'No skills yet. Start developing a new skill!',
                              style: Theme.of(context).textTheme.bodyMedium,
                            )
                          else if (displayedSkills.isEmpty)
                            Text(
                              'Nothing scheduled for today. Take the opportunity to practice any skill you like!',
                              style: Theme.of(context).textTheme.bodyMedium,
                            )
                          else
                            ...displayedSkills.asMap().entries.map((entry) {
                              final index = entry.key;
                              final skill = entry.value.skill;
                              final activityCount = entry.value.activityCount;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          skill.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$activityCount ${activityCount == 1 ? 'activity' : 'activities'}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Level ${skill.level}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  AppProgressBar(
                                    value: skill.levelProgress.clamp(0.0, 1.0),
                                  ),
                                  if (index < displayedSkills.length - 1)
                                    const SizedBox(height: 16),
                                ],
                              );
                            }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Displays the quests section.
                    Text(
                      'Your quests',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    AppCard(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      onTap: () => context.push('/quests'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$completedQuestCount / $totalQuestCount completed',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    'View all',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Displays progress toward completing quests.
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: progress),
                            duration: const Duration(milliseconds: 250),
                            builder: (context, value, child) {
                              return AppProgressBar(value: value);
                            },
                          ),

                          const SizedBox(height: 12),

                          if (activeQuests.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No active quests. Start a new adventure!',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            )
                          else
                            ...activeQuests.asMap().entries.map((entry) {
                              final index = entry.key;
                              final quest = entry.value;

                              // Retrieves the skills associated with this quest.
                              final questSkills = skills
                                  .where(
                                    (skill) =>
                                        quest.skillIds.contains(skill.id),
                                  )
                                  .map((skill) => skill.name)
                                  .toList();

                              return Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.circle_outlined,
                                          size: 20,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                quest.title,
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.bodyMedium,
                                              ),
                                              if (questSkills.isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Develops: ${questSkills.join(', ')}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '+${quest.playerExpReward} EXP',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.primary,
                                                  ),
                                            ),
                                            if (quest.skillExpReward > 0)
                                              Text(
                                                '+${quest.skillExpReward} Skill EXP',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (index < activeQuests.length - 1)
                                    const Divider(
                                      height: 1,
                                      thickness: 0.5,
                                      color: Color(0xFFEAE6DB),
                                    ),
                                ],
                              );
                            }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Displays the adventures section.
                    Text(
                      'Your adventures',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  size: 32,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Dungeons',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Coming soon',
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
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.explore_outlined,
                                  size: 32,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Expeditions',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Coming soon',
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
                        ),
                      ],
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
}
