import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ikigai/models/skill.dart';

import 'package:ikigai/models/quest.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/skill_provider.dart';
import 'package:ikigai/widgets/app_button.dart';

class QuestDetailScreen extends ConsumerStatefulWidget {
  final String? questId;

  const QuestDetailScreen({super.key, this.questId});

  @override
  ConsumerState<QuestDetailScreen> createState() => _QuestDetailScreenState();
}

class _QuestDetailScreenState extends ConsumerState<QuestDetailScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late QuestDifficulty _difficulty;
  late int _playerExpReward;
  late int _skillExpReward;

  final Set<String> _selectedSkillIds = {};
  final Map<String, int> _skillExpAllocations = {};

  @override
  void initState() {
    super.initState();

    // Retrieves the existing quest when editing.
    final quest = widget.questId == null
        ? null
        : ref.read(questProvider).getQuest(widget.questId!);

    _titleController = TextEditingController(text: quest?.title ?? '');
    _descriptionController = TextEditingController(
      text: quest?.description ?? '',
    );

    // Initializes the quest difficulty and EXP rewards.
    _difficulty = quest?.difficulty ?? QuestDifficulty.easy;
    _playerExpReward = quest?.playerExpReward ?? _difficulty.defaultPlayerExp;
    _skillExpReward = quest?.skillExpReward ?? 0;

    // Restores the existing skill associations and allocations.
    if (quest != null) {
      _selectedSkillIds.addAll(quest.skillIds);
      _skillExpAllocations.addAll(quest.skillExpAllocations);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // Calculates the total allocated Skill EXP.
  int get _totalAllocatedExp {
    return _skillExpAllocations.values.fold<int>(
      0,
      (total, amount) => total + amount,
    );
  }

  // Calculates the remaining Skill EXP.
  int get _remainingSkillExp {
    return _skillExpReward - _totalAllocatedExp;
  }

  // Checks whether the current Skill EXP allocation is valid.
  bool get _hasValidAllocation {
    if (_skillExpReward < 0) return false;

    if (_selectedSkillIds.isEmpty) {
      return _skillExpReward == 0 && _skillExpAllocations.isEmpty;
    }

    if (_skillExpAllocations.length != _selectedSkillIds.length) {
      return false;
    }

    if (!_selectedSkillIds.containsAll(_skillExpAllocations.keys)) {
      return false;
    }

    if (_skillExpAllocations.values.any((amount) => amount < 0)) {
      return false;
    }

    return _totalAllocatedExp == _skillExpReward;
  }

  // Updates the difficulty and its default EXP rewards.
  void _updateDifficulty(QuestDifficulty? difficulty) {
    if (difficulty == null) return;

    setState(() {
      _difficulty = difficulty;
      _playerExpReward = difficulty.defaultPlayerExp;

      // Only quests associated with skills receive a Skill EXP budget.
      _skillExpReward = _selectedSkillIds.isEmpty
          ? 0
          : difficulty.defaultSkillExp;

      // Resets allocations when the reward budget changes.
      _skillExpAllocations.clear();

      for (final skillId in _selectedSkillIds) {
        _skillExpAllocations[skillId] = 0;
      }
    });
  }

  // Adds or removes a skill association.
  void _toggleSkill(String skillId, bool selected) {
    setState(() {
      if (selected) {
        _selectedSkillIds.add(skillId);
        _skillExpAllocations[skillId] = 0;

        // Assigns the default Skill EXP budget when adding the first skill.
        if (_selectedSkillIds.length == 1) {
          _skillExpReward = _difficulty.defaultSkillExp;
        }
      } else {
        _selectedSkillIds.remove(skillId);
        _skillExpAllocations.remove(skillId);

        // Removes the Skill EXP budget when no skills are associated.
        if (_selectedSkillIds.isEmpty) {
          _skillExpReward = 0;
        }
      }
    });
  }

  // Updates the EXP allocated to an individual skill.
  void _updateSkillAllocation(String skillId, String value) {
    final amount = int.tryParse(value);

    if (amount == null || amount < 0) return;

    setState(() {
      _skillExpAllocations[skillId] = amount;
    });
  }

  // Saves a new quest or updates an existing quest.
  void _saveQuest() {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();

    if (title.isEmpty) return;

    if (_playerExpReward < 0 || !_hasValidAllocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please allocate all Skill EXP before saving.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final provider = ref.read(questProvider);

    if (widget.questId == null) {
      // Creates a new quest.
      provider.addQuest(
        Quest(
          id: provider.generateQuestId(),
          title: title,
          description: description,
          difficulty: _difficulty,
          playerExpReward: _playerExpReward,
          skillExpReward: _skillExpReward,
          skillIds: _selectedSkillIds.toList(),
          skillExpAllocations: Map.from(_skillExpAllocations),
        ),
      );
    } else {
      // Retrieves the existing quest before updating it.
      final currentQuest = provider.getQuest(widget.questId!);

      if (currentQuest == null || currentQuest.isDone) return;

      provider.editQuest(
        Quest(
          id: currentQuest.id,
          title: title,
          description: description,
          difficulty: _difficulty,
          playerExpReward: _playerExpReward,
          skillExpReward: _skillExpReward,
          skillIds: _selectedSkillIds.toList(),
          skillExpAllocations: Map.from(_skillExpAllocations),
          deadline: currentQuest.deadline,
        ),
      );
    }

    // Captures the messenger before navigating away.
    final messenger = ScaffoldMessenger.of(context);

    // Closes the screen after saving.
    context.pop();

    if (widget.questId != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Quest updated.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  // Confirms and handles quest deletion.
  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete quest?'),
          content: const Text('Are you sure you want to delete this quest?'),
          actions: [
            TextButton(
              onPressed: () => dialogContext.pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final messenger = ScaffoldMessenger.of(context);

                ref.read(questProvider).deleteQuest(widget.questId!);

                dialogContext.pop();
                context.pop();

                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Quest deleted.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watches the existing quest when editing.
    final currentQuest = widget.questId == null
        ? null
        : ref.watch(
            questProvider.select(
              (notifier) => notifier.getQuest(widget.questId!),
            ),
          );

    // Watches available skills for quest associations.
    final skills = ref.watch(
      skillProvider.select((notifier) => notifier.skills),
    );

    // Handles quests that have already been deleted.
    if (widget.questId != null && currentQuest == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('This quest no longer exists.'),
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Screen header.
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Text(
                      widget.questId == null ? 'New quest' : 'Edit quest',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (widget.questId != null)
                    IconButton(
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_outline),
                      color: Theme.of(context).colorScheme.error,
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),

            // Scrollable quest form.
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Quest title.
                  Text(
                    'Quest title',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _titleController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'What do you want to accomplish?',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quest description.
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _descriptionController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Describe your quest...',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quest difficulty.
                  Text(
                    'Difficulty',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<QuestDifficulty>(
                    initialValue: _difficulty,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: QuestDifficulty.values.map((difficulty) {
                      return DropdownMenuItem(
                        value: difficulty,
                        child: Text(difficulty.displayName),
                      );
                    }).toList(),
                    onChanged: _updateDifficulty,
                  ),

                  const SizedBox(height: 24),

                  // Displays the default EXP rewards.
                  Text(
                    'EXP rewards',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _buildRewardRow('Player EXP', _playerExpReward),
                  const SizedBox(height: 8),
                  _buildRewardRow('Skill EXP budget', _skillExpReward),

                  const SizedBox(height: 24),

                  // Skill associations.
                  Text(
                    'Skills developed',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select the skills that this quest will help develop.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (skills.isEmpty)
                    const Text(
                      'Create a skill before associating it with a quest.',
                    )
                  else
                    ...skills.map((skill) {
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(skill.name),
                        subtitle: Text(skill.category.displayName),
                        value: _selectedSkillIds.contains(skill.id),
                        onChanged: (selected) {
                          _toggleSkill(skill.id, selected ?? false);
                        },
                      );
                    }),

                  // Skill EXP allocation fields.
                  if (_selectedSkillIds.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Distribute Skill EXP',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Allocate the entire Skill EXP budget across your selected skills.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),

                    ...skills
                        .where((skill) => _selectedSkillIds.contains(skill.id))
                        .map((skill) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    skill.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 100,
                                  child: TextFormField(
                                    key: ValueKey(skill.id),
                                    initialValue:
                                        (_skillExpAllocations[skill.id] ?? 0)
                                            .toString(),
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    decoration: const InputDecoration(
                                      suffixText: 'EXP',
                                      border: OutlineInputBorder(),
                                    ),
                                    onChanged: (value) {
                                      _updateSkillAllocation(skill.id, value);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                    const Divider(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total allocated'),
                        Text(
                          '$_totalAllocatedExp / $_skillExpReward EXP',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _remainingSkillExp == 0
                          ? 'All Skill EXP has been allocated.'
                          : _remainingSkillExp > 0
                          ? '$_remainingSkillExp EXP remaining to allocate.'
                          : '${_remainingSkillExp.abs()} EXP over budget.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _remainingSkillExp == 0
                            ? Colors.green
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                ],
              ),
            ),

            // Save button.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _titleController,
                builder: (context, value, child) {
                  final canSave =
                      value.text.trim().isNotEmpty && _hasValidAllocation;

                  return SizedBox(
                    width: double.infinity,
                    child: AppButton(
                      label: widget.questId == null
                          ? 'Create quest'
                          : 'Save changes',
                      onPressed: canSave ? _saveQuest : null,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Displays an EXP reward and its amount.
  Widget _buildRewardRow(String label, int amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text('$amount EXP', style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
