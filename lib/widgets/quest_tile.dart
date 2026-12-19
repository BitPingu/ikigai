import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:ikigai/models/quest.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/widgets/app_card.dart';

class QuestTile extends ConsumerWidget {
  final Quest quest;
  final Animation<double> animation;
  final VoidCallback? onClicked;

  const QuestTile({
    super.key,
    required this.quest,
    required this.animation,
    required this.onClicked,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watches this quest for changes, including its completion status.
    // Falls back to the original quest if it has been removed from the provider.
    final currentQuest = ref.watch(
      questProvider.select((notifier) {
        for (final item in notifier.quests) {
          if (item.id == quest.id) return item;
        }

        return quest;
      }),
    );

    // Animates the card's height when it is inserted or removed from the list.
    return SizeTransition(
      sizeFactor: animation,
      child: buildItem(context, ref, currentQuest),
    );
  }

  Widget buildItem(BuildContext context, WidgetRef ref, Quest currentQuest) {
    final colorScheme = Theme.of(context).colorScheme;

    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    final difficultyColor = switch (currentQuest.difficulty) {
      QuestDifficulty.easy => Colors.green,
      QuestDifficulty.medium => Colors.amber,
      QuestDifficulty.hard => Colors.deepOrange,
      QuestDifficulty.epic => Colors.purple,
    };

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final difficultyTextColor = isDark
        ? difficultyColor.shade300
        : difficultyColor.shade800;

    // Displays the quest as an individual card.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: AnimatedOpacity(
          opacity: currentQuest.isDone ? 0.55 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Makes the quest details tappable to open the edit screen.
              Expanded(
                child: InkWell(
                  onTap: currentQuest.isDone
                      ? null
                      : () {
                          context.push('/new-quest/${currentQuest.id}');
                        },
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Displays the quest title.
                      Text(
                        currentQuest.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: currentQuest.isDone
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                          decoration: currentQuest.isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),

                      // Displays the quest description when available.
                      if (currentQuest.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          currentQuest.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],

                      const SizedBox(height: 10),

                      // Displays the difficulty badge.
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: difficultyColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: difficultyColor.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          currentQuest.difficulty.displayName,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: difficultyTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Displays the EXP rewards.
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          _buildRewardLabel(
                            context,
                            Icons.star_outline,
                            '${currentQuest.playerExpReward} Player EXP',
                          ),
                          if (currentQuest.skillExpReward > 0)
                            _buildRewardLabel(
                              context,
                              Icons.auto_awesome_outlined,
                              '${currentQuest.skillExpReward} Skill EXP',
                            ),
                        ],
                      ),

                      // Displays the skills associated with this quest.
                      if (currentQuest.skillIds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          currentQuest.skillIds.length == 1
                              ? 'Skill developed'
                              : 'Skills developed',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: currentQuest.skillIds.map((skillId) {
                            final skill = skills.where(
                              (item) => item.id == skillId,
                            );

                            if (skill.isEmpty) return const SizedBox.shrink();

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              child: Text(
                                skill.first.name,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Displays the circular quest completion button.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: currentQuest.isDone ? null : onClicked,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: currentQuest.isDone
                            ? null
                            : Border.all(
                                color: colorScheme.primary,
                                width: 1.5,
                              ),
                        color: currentQuest.isDone
                            ? colorScheme.primary
                            : Colors.transparent,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.check,
                          key: ValueKey(currentQuest.isDone),
                          color: currentQuest.isDone
                              ? colorScheme.onPrimary
                              : colorScheme.primary,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Builds a compact label for displaying an EXP reward.
  Widget _buildRewardLabel(BuildContext context, IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// Displays a completed quest in the quest history.
class CompletedQuestTile extends ConsumerWidget {
  final Quest quest;

  const CompletedQuestTile({super.key, required this.quest});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Retrieves the skills associated with this quest.
    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    final colorScheme = Theme.of(context).colorScheme;

    // Formats the quest completion date.
    final completedDate = quest.completedAt == null
        ? null
        : DateFormat.yMMMd().format(quest.completedAt!);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Icon(Icons.check_circle, color: colorScheme.primary),
          title: Text(
            quest.title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            [
              quest.difficulty.displayName,
              if (completedDate != null) 'Completed $completedDate',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          children: [
            if (quest.description.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  quest.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Displays the Player EXP reward.
            _buildRewardRow(context, 'Player EXP', '+${quest.playerExpReward}'),

            // Displays each associated skill and its allocated EXP.
            if (quest.skillIds.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  quest.skillIds.length == 1
                      ? 'Skill developed'
                      : 'Skills developed',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),

              ...quest.skillIds.map((skillId) {
                final skill = skills.where((item) => item.id == skillId);

                final skillName = skill.isEmpty
                    ? 'Deleted skill'
                    : skill.first.name;

                final exp = quest.skillExpAllocations[skillId] ?? 0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _buildRewardRow(context, skillName, '+$exp EXP'),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  // Builds a consistent row for displaying earned EXP.
  Widget _buildRewardRow(BuildContext context, String label, String reward) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Text(
          reward,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }
}
