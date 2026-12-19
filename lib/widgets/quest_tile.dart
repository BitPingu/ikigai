import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:ikigai/models/quest.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';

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

    // Animates the row's height when it is inserted or removed from the list.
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

    // Provides a Material surface for the row's ink effects.
    return Material(
      color: Colors.transparent,
      child: Row(
        children: [
          // Makes the quest details tappable to open the edit screen.
          Expanded(
            child: InkWell(
              onTap: currentQuest.isDone
                  ? null
                  : () {
                      context.push('/new-quest/${currentQuest.id}');
                    },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 10,
                ),
                child: AnimatedOpacity(
                  opacity: currentQuest.isDone ? 0.55 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Displays the quest title.
                      Text(
                        currentQuest.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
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
                        const SizedBox(height: 2),
                        Text(
                          currentQuest.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],

                      const SizedBox(height: 4),

                      // Displays the difficulty and Player EXP reward.
                      Text(
                        '${currentQuest.difficulty.displayName} · '
                        '${currentQuest.playerExpReward} Player EXP',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),

                      // Displays the Skill EXP budget when applicable.
                      if (currentQuest.skillExpReward > 0)
                        Text(
                          '${currentQuest.skillExpReward} Skill EXP',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),

                      // Displays the skills associated with this quest.
                      if (currentQuest.skillIds.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: currentQuest.skillIds.map((skillId) {
                            final skill = skills.where(
                              (item) => item.id == skillId,
                            );

                            if (skill.isEmpty) return const SizedBox.shrink();

                            return Chip(
                              label: Text(skill.first.name),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              padding: EdgeInsets.zero,
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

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
                        : Border.all(color: colorScheme.primary, width: 1.5),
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

    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      leading: Icon(Icons.check_circle, color: colorScheme.primary),
      title: Text(quest.title, style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(
        [
          quest.difficulty.displayName,
          if (completedDate != null) 'Completed $completedDate',
        ].join(' · '),
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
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
              'Skills developed',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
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
