import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ikigai/models/quest.dart';
import 'package:ikigai/providers/quest_provider.dart';
import 'package:ikigai/providers/scroll_to_top_provider.dart';
import 'package:ikigai/widgets/app_section_header.dart';
import 'package:ikigai/widgets/quest_tile.dart';

class QuestsScreen extends ConsumerStatefulWidget {
  const QuestsScreen({super.key});

  @override
  ConsumerState<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends ConsumerState<QuestsScreen> {
  // Controls the animated quest list.
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  // Maintains the active quests currently displayed in the animated list.
  late List<Quest> _displayedQuests;

  // Tracks quests waiting for their completion animation to finish.
  final Set<String> _pendingCompletionIds = {};

  // Controls whether completed quest history is expanded.
  bool _showCompletedQuests = false;

  // Checks whether any active quests are currently displayed.
  bool get _hasDisplayedQuests => _displayedQuests.isNotEmpty;

  // Counts quests that have not yet been completed.
  int get _activeQuestCount => _displayedQuests.length;

  // Controls the main screen's scroll position.
  final ScrollController _scrollController = ScrollController();
  late final ScrollToTopController _scrollToTopController;

  @override
  void initState() {
    super.initState();

    // Registers the Quests screen's scroll controller.
    _scrollToTopController = ref.read(scrollToTopProvider);
    _scrollToTopController.register(2, _scrollController);

    // Initialize the displayed list with active quests only.
    _displayedQuests = ref
        .read(questProvider)
        .quests
        .where((quest) => !quest.isDone)
        .toList();
  }

  @override
  void dispose() {
    // Unregisters the Quests screen's scroll controller.
    _scrollToTopController.unregister(2, _scrollController);

    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Listen for changes to the quest list.
    ref.listen(questProvider.select((notifier) => notifier.quests), (
      previous,
      next,
    ) {
      if (previous == null) return;

      // Only active quests should appear in the animated list.
      final previousActive = previous.where((quest) => !quest.isDone).toList();

      final nextActive = next.where((quest) => !quest.isDone).toList();

      // Find quests that were removed or completed.
      final removedQuests = previousActive
          .where(
            (oldQuest) =>
                !nextActive.any((newQuest) => newQuest.id == oldQuest.id),
          )
          .toList();

      // Find newly added active quests.
      final addedQuests = nextActive
          .where(
            (newQuest) =>
                !previousActive.any((oldQuest) => oldQuest.id == newQuest.id),
          )
          .toList();

      // Remove quests in descending index order to preserve list positions.
      removedQuests.sort((a, b) {
        final indexA = _displayedQuests.indexWhere((quest) => quest.id == a.id);
        final indexB = _displayedQuests.indexWhere((quest) => quest.id == b.id);

        return indexB.compareTo(indexA);
      });

      for (final removedQuest in removedQuests) {
        final removedIndex = _displayedQuests.indexWhere(
          (quest) => quest.id == removedQuest.id,
        );

        if (removedIndex == -1) continue;

        final quest = _displayedQuests.removeAt(removedIndex);

        // Clear the pending completion when its quest leaves the list.
        _pendingCompletionIds.remove(quest.id);

        // Animate the quest out of the active list.
        _listKey.currentState?.removeItem(
          removedIndex,
          (context, animation) =>
              QuestTile(quest: quest, animation: animation, onClicked: () {}),
          duration: const Duration(milliseconds: 150),
        );
      }

      // Insert new quests in the same order as the provider list.
      for (final addedQuest in addedQuests) {
        final nextIndex = nextActive.indexWhere(
          (quest) => quest.id == addedQuest.id,
        );

        // Find the corresponding position in the displayed list.
        final insertionIndex = nextActive
            .take(nextIndex)
            .where(
              (quest) => _displayedQuests.any(
                (displayedQuest) => displayedQuest.id == quest.id,
              ),
            )
            .length;

        // Insert the new quest into the displayed list.
        _displayedQuests.insert(insertionIndex, addedQuest);

        // Animate the new quest into the list.
        _listKey.currentState?.insertItem(
          insertionIndex,
          duration: const Duration(milliseconds: 150),
        );
      }

      // Update existing active quests.
      for (final updatedQuest in nextActive) {
        final index = _displayedQuests.indexWhere(
          (quest) => quest.id == updatedQuest.id,
        );

        if (index != -1) {
          _displayedQuests[index] = updatedQuest;
        }
      }

      setState(() {});
    });

    // Retrieves all quests for the history section.
    final quests = ref.watch(
      questProvider.select((notifier) => notifier.quests),
    );

    // Retrieves completed quests.
    final completedQuests = quests
        .where((quest) => quest.isDone)
        .toList()
        .reversed
        .toList();

    // Read shared quest progress.
    final completedQuestCount = ref.watch(
      questProvider.select((notifier) => notifier.completedQuestCount),
    );

    final totalQuestCount = ref.watch(
      questProvider.select((notifier) => notifier.totalQuestCount),
    );

    // Calculate overall quest completion progress.
    final progress = totalQuestCount == 0
        ? 0.0
        : (completedQuestCount / totalQuestCount).clamp(0.0, 1.0);

    // Formats the active quest count for the section heading.
    final activeQuestLabel = _activeQuestCount == 0
        ? 'No active quests'
        : '$_activeQuestCount ${_activeQuestCount == 1 ? 'quest' : 'quests'}';

    final colorScheme = Theme.of(context).colorScheme;

    // Determines the progress bar background based on the current theme.
    final progressBackgroundColor =
        Theme.of(context).brightness == Brightness.light
        ? const Color(0xFFDCE5D8)
        : const Color(0xFF3B493C);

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
                    onPressed: () => context.push('/new-quest'),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Quest'),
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
                            'Quests',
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
                              'Complete quests and earn EXP as you progress.',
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
                    // Displays overall quest completion progress.
                    AppSectionHeader(
                      title: 'Quest progress',
                      actionLabel:
                          '$completedQuestCount / $totalQuestCount completed',
                      animatedActionLabel: true,
                    ),

                    const SizedBox(height: 12),

                    // Animates changes to quest completion progress.
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: const Duration(milliseconds: 250),
                      builder: (context, value, child) {
                        return LinearProgressIndicator(
                          value: value,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(8),
                          backgroundColor: progressBackgroundColor,
                          color: colorScheme.primary,
                        );
                      },
                    ),

                    const SizedBox(height: 20),

                    // Displays the active quest count beside the section heading.
                    AppSectionHeader(
                      title: 'Active quests',
                      actionLabel: activeQuestLabel,
                    ),

                    const SizedBox(height: 4),

                    // Displays the animated active quest list.
                    Stack(
                      children: [
                        AnimatedList(
                          key: _listKey,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          initialItemCount: _displayedQuests.length,
                          itemBuilder: (context, index, animation) {
                            final quest = _displayedQuests[index];

                            return QuestTile(
                              key: ValueKey(quest.id),
                              quest: quest,
                              animation: animation,
                              onClicked: () => _completeQuest(quest),
                            );
                          },
                        ),

                        // Shows the empty state when there are no active quests.
                        if (!_hasDisplayedQuests)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.task_alt,
                                    size: 44,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No active quests',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Your next adventure starts with a new quest.',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Displays the completed quest history.
                    Row(
                      children: [
                        Expanded(
                          child: AppSectionHeader(
                            title: 'Completed quests',
                            actionLabel:
                                '${completedQuests.length} ${completedQuests.length == 1 ? 'quest' : 'quests'}',
                          ),
                        ),
                        IconButton(
                          tooltip: _showCompletedQuests
                              ? 'Collapse completed quests'
                              : 'Expand completed quests',
                          onPressed: () {
                            setState(() {
                              _showCompletedQuests = !_showCompletedQuests;
                            });
                          },
                          icon: AnimatedRotation(
                            turns: _showCompletedQuests ? 0.5 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: const Icon(Icons.expand_more),
                          ),
                        ),
                      ],
                    ),

                    // Expands or collapses the completed quest list.
                    AnimatedCrossFade(
                      firstChild: const SizedBox(width: double.infinity),
                      secondChild: Column(
                        children: [
                          if (completedQuests.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: Text(
                                  'Completed quests will appear here.',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                            )
                          else
                            ...completedQuests.map(
                              (quest) => CompletedQuestTile(
                                key: ValueKey(quest.id),
                                quest: quest,
                              ),
                            ),
                        ],
                      ),
                      crossFadeState: _showCompletedQuests
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 250),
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

  // Handles quest completion and its removal from the active list.
  void _completeQuest(Quest quest) {
    // Prevents the same quest from being completed more than once.
    if (quest.isDone || _pendingCompletionIds.contains(quest.id)) return;

    _pendingCompletionIds.add(quest.id);

    // Attempts to complete the quest and award its rewards.
    final completed = ref.read(questProvider).markQuestComplete(quest.id);

    if (!completed) {
      _pendingCompletionIds.remove(quest.id);
      return;
    }

    // Shows a completion confirmation with the Player EXP reward.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Quest completed! Gained ${quest.playerExpReward} Player EXP.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
