import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:ikigai/models/skill.dart';
import 'package:ikigai/widgets/app_card.dart';
import 'package:ikigai/widgets/app_progress_bar.dart';

// Displays a skill's progression, category, and activity status.
class SkillTile extends StatelessWidget {
  final Skill skill;
  final String status;

  const SkillTile({super.key, required this.skill, required this.status});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final remainingExp = skill.expToNextLevel - skill.exp;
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
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/skills/${skill.id}'),
      border: status == 'Scheduled today'
          ? BorderSide(color: scheduledColor.withValues(alpha: 0.35))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (status.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            const SizedBox(height: 6),
          ],

          Row(
            children: [
              Expanded(
                child: Text(
                  skill.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            const SizedBox(height: 4),
            Text(
              skill.description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],

          const SizedBox(height: 10),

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

          const SizedBox(height: 6),

          AppProgressBar(value: skill.levelProgress),

          const SizedBox(height: 4),

          Text(
            '$remainingExp EXP to next level',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
