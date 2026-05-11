import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../app/app_theme.dart';
import 'dashboard_provider.dart';
import 'widgets/task_ring.dart';
import 'widgets/date_header.dart';
import 'widgets/master_ring.dart';
import 'widgets/weekly_strip.dart';
import 'widgets/create_task_sheet.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).load();
    });
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  void _openCreateSheet() {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateTaskSheet(messenger: messenger),
    );
  }

  Future<void> _openDatePicker(BuildContext context) async {
    final current = ref.read(dashboardProvider).selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null && context.mounted) {
      ref.read(dashboardProvider.notifier).goToDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);
    final notifier = ref.read(dashboardProvider.notifier);
    final theme = Theme.of(context);

    final isToday = _isToday(state.selectedDate);
    final completed = state.tasks.where((t) => t.isCompleted).length;
    final total = state.tasks.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton:
          isToday ? _GradientFab(onTap: _openCreateSheet) : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'StreakWall',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          if (total > 0)
            Padding(
              padding: const EdgeInsets.only(right: Spacing.sm),
              child: Center(
                child: _CompletionBadge(completed: completed, total: total),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          DateHeader(
            date: state.selectedDate,
            onPrevious: notifier.goToPreviousDay,
            onNext: notifier.goToNextDay,
            onPickDate: () => _openDatePicker(context),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: notifier.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  // ── Master Ring ──────────────────────────────────────────
                  _RingCard(completed: completed, total: total),

                  // ── Weekly Strip ─────────────────────────────────────────
                  _WeeklyCard(days: state.weeklyProgress),

                  // ── Section divider ──────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        Spacing.md, Spacing.sm, Spacing.md, 0),
                    child: Row(
                      children: [
                        Text(
                          isToday ? 'TODAY\'S TASKS' : 'TASKS',
                          style: GoogleFonts.urbanist(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        const Expanded(
                          child: Divider(
                            color: AppColors.border,
                            height: 1,
                          ),
                        ),
                        // Read-only badge for past days
                        if (!isToday) ...[
                          const SizedBox(width: Spacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.border.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'READ ONLY',
                              style: GoogleFonts.urbanist(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Spacing.xs),

                  // ── Error banner ─────────────────────────────────────────
                  if (state.error != null) _ErrorBanner(message: state.error!),

                  // ── Task list / empty / loading ──────────────────────────
                  if (state.isLoading && total == 0)
                    const Padding(
                      padding: EdgeInsets.all(Spacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (!state.isLoading && total == 0)
                    isToday
                        ? _TodayEmptyState(onRefresh: notifier.load)
                        : const _PastDayEmptyState()
                  else
                    ...state.tasks.map(
                      (task) => TaskRing(
                        key: ValueKey(task.id),
                        title: task.title,
                        colorHex: task.colorHex,
                        isCompleted: task.isCompleted,
                        priority: task.priority,
                        category: task.category,
                        // Past days are read-only — null disables the InkWell
                        onTap: isToday
                            ? () => notifier.toggleTask(task.id)
                            : null,
                      ),
                    ),

                  const SizedBox(height: Spacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Master Ring card ──────────────────────────────────────────────────────────

class _RingCard extends StatelessWidget {
  final int completed;
  final int total;

  const _RingCard({required this.completed, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
          Spacing.md, Spacing.sm, Spacing.md, Spacing.sm),
      padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Center(
        child: MasterRing(completed: completed, total: total),
      ),
    );
  }
}

// ── Weekly Strip card ─────────────────────────────────────────────────────────

class _WeeklyCard extends StatelessWidget {
  final List<DayProgress> days;

  const _WeeklyCard({required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(Spacing.md, 0, Spacing.md, Spacing.sm),
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: WeeklyStrip(days: days, today: DateTime.now()),
    );
  }
}

// ── Gradient FAB (today only) ─────────────────────────────────────────────────

class _GradientFab extends StatelessWidget {
  final VoidCallback onTap;

  const _GradientFab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.electricBlue, AppColors.neonCyan],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.electricBlue.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: const SizedBox(
            width: 56,
            height: 56,
            child: Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _CompletionBadge extends StatelessWidget {
  final int completed;
  final int total;

  const _CompletionBadge({required this.completed, required this.total});

  @override
  Widget build(BuildContext context) {
    final isDone = completed == total && total > 0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDone
            ? AppColors.neonGreen.withValues(alpha: 0.15)
            : AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDone ? AppColors.neonGreen : AppColors.border,
          width: 1,
        ),
      ),
      child: Text(
        '$completed / $total',
        style: GoogleFonts.urbanist(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: isDone ? AppColors.neonGreen : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.xs),
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: AppColors.hotRed.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppColors.hotRed.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        message,
        style: GoogleFonts.urbanist(
          color: AppColors.hotRed,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// Today: no tasks yet — invite user to create one
class _TodayEmptyState extends StatelessWidget {
  final VoidCallback onRefresh;
  const _TodayEmptyState({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.task_alt_rounded, size: 56, color: AppColors.border),
          const SizedBox(height: Spacing.md),
          Text(
            'No tasks yet',
            style: GoogleFonts.urbanist(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            'Tap + to create your first task for today.',
            textAlign: TextAlign.center,
            style: GoogleFonts.urbanist(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: Spacing.lg),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}

// Past day: nothing was logged — read-only placeholder
class _PastDayEmptyState extends StatelessWidget {
  const _PastDayEmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.xl, vertical: Spacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Illustration — swap for Image.asset('assets/no_history.gif') when ready
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.card,
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 52,
                  color: AppColors.border,
                ),
                Positioned(
                  bottom: 24,
                  right: 24,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border, width: 1),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            'Nothing logged',
            style: GoogleFonts.urbanist(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            'No tasks were created for this day.\nTasks can only be added for today.',
            textAlign: TextAlign.center,
            style: GoogleFonts.urbanist(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

