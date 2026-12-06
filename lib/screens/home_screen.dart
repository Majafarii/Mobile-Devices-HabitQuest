import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../models/user_progress.dart';
import '../services/quote_service.dart';
import '../services/xp_engine.dart';
import '../theme/app_colors.dart';

// Home tab with account quests and live XP progress.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.progress,
    required this.habits,
    required this.completed,
    required this.xpEngine,
    required this.quoteService,
    required this.onCompletionChanged,
    required this.onHabitTap,
  });

  final UserProgress progress;
  final List<Habit> habits;
  final List<bool> completed;
  final XpEngine xpEngine;
  final QuoteService quoteService;

  // The parent handles saving changes so progress stays consistent between tabs.
  final void Function(int index, bool isComplete) onCompletionChanged;
  final ValueChanged<Habit> onHabitTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('HabitQuest', style: textTheme.displayLarge),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    '${progress.completedTodayCount}/${habits.length} TODAY',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Build consistency, one quest at a time.',
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),

          // Dynamic XP and leveling progress.
          _buildProgressCard(context),

          const SizedBox(height: 16),
          MotivationalQuoteCard(quoteService: quoteService),
          const SizedBox(height: 24),
          Text("Today's Quests", style: textTheme.titleLarge),
          const SizedBox(height: 12),
          if (habits.isEmpty)
            _buildEmptyState(context)
          else
            for (var index = 0; index < habits.length; index++)
              _buildHabitCard(context, index),
        ],
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.stars_rounded, color: AppColors.pink),
                const SizedBox(width: 8),
                Text('Level ${xpEngine.level}', style: textTheme.titleLarge),
                const Spacer(),
                Flexible(
                  child: Text(
                    '${xpEngine.totalXp} total XP',
                    style: textTheme.labelMedium,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '${xpEngine.currentLevelXp} / '
              '${xpEngine.xpNeededForNextLevel} XP to next level',
              style: textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: xpEngine.levelProgress,
                minHeight: 9,
                color: AppColors.pink,
                backgroundColor: colors.primaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHabitCard(BuildContext context, int index) {
    final habit = habits[index];
    final isCompleted = completed[index];

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        onTap: () => onHabitTap(habit),
        title: Text(
          habit.name,
          style: textTheme.titleMedium?.copyWith(
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            color: isCompleted ? colors.onSurfaceVariant : colors.onSurface,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${habit.category} - ${habit.frequency}',
                style: textTheme.labelMedium,
              ),
              if (habit.description.isNotEmpty)
                Text(
                  habit.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall,
                ),
              Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 17,
                    color: AppColors.streak,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${habit.streak} day streak',
                    style: textTheme.labelMedium,
                  ),
                  if (habit.reminderTime != null) ...[
                    const SizedBox(width: 10),
                    const Icon(Icons.access_time_rounded, size: 15),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        habit.reminderTime!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        trailing: Checkbox(
          value: isCompleted,
          activeColor: AppColors.success,
          onChanged: (value) => onCompletionChanged(index, value ?? false),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.flag_outlined, size: 34, color: AppColors.pink),
            const SizedBox(height: 10),
            Text('No quests yet', style: textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Add a habit to start building your journey.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

// Loads once per card lifetime and ignores completion after the card is gone.
class MotivationalQuoteCard extends StatefulWidget {
  const MotivationalQuoteCard({super.key, required this.quoteService});

  final QuoteService quoteService;

  @override
  State<MotivationalQuoteCard> createState() => _MotivationalQuoteCardState();
}

class _MotivationalQuoteCardState extends State<MotivationalQuoteCard> {
  QuoteResult? _result;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuote();
  }

  Future<void> _loadQuote() async {
    // The service caches this future so tab changes and rebuilds do not refetch.
    final result = await widget.quoteService.fetchRandomQuote();
    if (!mounted) return;
    setState(() {
      _result = result;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final result = _result;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.format_quote_rounded, color: AppColors.pink),
            const SizedBox(width: 10),
            Expanded(
              child: _isLoading
                  ? Semantics(
                      label: 'Loading motivational quote',
                      child: const LinearProgressIndicator(),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result!.quote.text,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          result.isFallback
                              ? 'Offline content - ${result.quote.author}'
                              : result.quote.author,
                          style: textTheme.labelMedium,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
