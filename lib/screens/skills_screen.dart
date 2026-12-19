import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ikigai/models/skill.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/widgets/app_card.dart';
import 'package:ikigai/widgets/app_progress_bar.dart';

class SkillsScreen extends ConsumerStatefulWidget {
  const SkillsScreen({super.key});

  @override
  ConsumerState<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends ConsumerState<SkillsScreen> {
  SkillCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    // Reads the user's current skills.
    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    // Filters skills by the selected category.
    final filteredSkills = skills.where((skill) {
      return _selectedCategory == null || skill.category == _selectedCategory;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Screen heading and add skill button.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Skills',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton.filled(
                      onPressed: _showAddSkillDialog,
                      icon: const Icon(Icons.add),
                      tooltip: 'Add skill',
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  'Develop your abilities and track your progress.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 20),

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
                      child: _buildSkillCard(context, skill),
                    ),
                  ),
              ],
            ),
          ),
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

  // Builds a card displaying a skill's progression.
  Widget _buildSkillCard(BuildContext context, Skill skill) {
    final colorScheme = Theme.of(context).colorScheme;
    final remainingExp = skill.expToNextLevel - skill.exp;

    return AppCard(
      onTap: () => context.push('/skills/${skill.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              Text(
                skill.category.displayName,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Skill description.
          if (skill.description.isNotEmpty)
            Text(
              skill.description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),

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
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    SkillCategory selectedCategory = SkillCategory.physical;

    final skillProviderNotifier = ref.read(skillProvider);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add skill'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Skill name',
                        hintText: 'e.g. Programming',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'What do you want to improve?',
                      ),
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<SkillCategory>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: SkillCategory.values.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category.displayName),
                        );
                      }).toList(),
                      onChanged: (category) {
                        if (category == null) return;

                        setDialogState(() {
                          selectedCategory = category;
                        });
                      },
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
                    final name = nameController.text.trim();

                    if (name.isEmpty) return;

                    // Creates the skill using the provider's ID generator.
                    skillProviderNotifier.addSkill(
                      Skill(
                        id: skillProviderNotifier.generateSkillId(),
                        name: name,
                        description: descriptionController.text.trim(),
                        category: selectedCategory,
                      ),
                    );

                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Add skill'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
