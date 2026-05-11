import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:intl/intl.dart';
import '../../core/graphql/graphql_service.dart';
import '../../core/graphql/graphql_operations.dart';

// ── Data models ────────────────────────────────────────────────────────────────

class DayProgress {
  final String date;
  final int totalTasks;
  final int completedTasks;

  const DayProgress({
    required this.date,
    required this.totalTasks,
    required this.completedTasks,
  });

  double get ratio => totalTasks == 0 ? 0.0 : completedTasks / totalTasks;

  factory DayProgress.fromJson(Map<String, dynamic> json) => DayProgress(
        date: json['date'] as String,
        totalTasks: json['totalTasks'] as int,
        completedTasks: json['completedTasks'] as int,
      );
}

class DashboardTask {
  final String id;
  final String title;
  final String colorHex;
  final bool isCompleted;
  final String? logId;
  final String priority;
  final String category;

  const DashboardTask({
    required this.id,
    required this.title,
    required this.colorHex,
    required this.isCompleted,
    this.logId,
    this.priority = 'medium',
    this.category = 'other',
  });

  DashboardTask copyWith({bool? isCompleted}) => DashboardTask(
        id: id,
        title: title,
        colorHex: colorHex,
        isCompleted: isCompleted ?? this.isCompleted,
        logId: logId,
        priority: priority,
        category: category,
      );

  factory DashboardTask.fromJson(Map<String, dynamic> taskWithLog) {
    final task = taskWithLog['task'] as Map<String, dynamic>;
    final log = taskWithLog['log'] as Map<String, dynamic>?;
    return DashboardTask(
      id: task['id'] as String,
      title: task['title'] as String,
      colorHex: task['color'] as String,
      isCompleted: log?['isCompleted'] as bool? ?? false,
      logId: log?['id'] as String?,
      priority: task['priority'] as String? ?? 'medium',
      category: task['category'] as String? ?? 'other',
    );
  }
}

// ── State ─────────────────────────────────────────────────────────────────────

class DashboardState {
  final DateTime selectedDate;
  final List<DashboardTask> tasks;
  final List<DayProgress> weeklyProgress;
  final bool isLoading;
  final String? error;

  const DashboardState({
    required this.selectedDate,
    required this.tasks,
    required this.weeklyProgress,
    required this.isLoading,
    this.error,
  });

  factory DashboardState.initial() => DashboardState(
        selectedDate: DateTime.now(),
        tasks: const [],
        weeklyProgress: const [],
        isLoading: false,
      );

  DashboardState copyWith({
    DateTime? selectedDate,
    List<DashboardTask>? tasks,
    List<DayProgress>? weeklyProgress,
    bool? isLoading,
    String? Function()? error,
  }) =>
      DashboardState(
        selectedDate: selectedDate ?? this.selectedDate,
        tasks: tasks ?? this.tasks,
        weeklyProgress: weeklyProgress ?? this.weeklyProgress,
        isLoading: isLoading ?? this.isLoading,
        error: error != null ? error() : this.error,
      );

  String get formattedDate => DateFormat('yyyy-MM-dd').format(selectedDate);
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class DashboardNotifier extends Notifier<DashboardState> {
  @override
  DashboardState build() => DashboardState.initial();

  GraphQLClient get _client => ref.read(graphqlClientProvider);

  // Monday of the week containing [date], formatted as YYYY-MM-DD
  String _weekStart(DateTime date) {
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return DateFormat('yyyy-MM-dd').format(monday);
  }

  // ── Load dashboard ──────────────────────────────────────────────────────────

  Future<void> load({DateTime? date}) async {
    final targetDate = date ?? state.selectedDate;
    final dateStr = DateFormat('yyyy-MM-dd').format(targetDate);
    final weekStr = _weekStart(targetDate);

    state = state.copyWith(
      selectedDate: targetDate,
      isLoading: true,
      error: () => null,
    );

    // Fetch dashboard and weekly progress in parallel
    final results = await Future.wait([
      _client.query(QueryOptions(
        document: gql(kGetDashboard),
        variables: {'date': dateStr},
        fetchPolicy: FetchPolicy.networkOnly,
      )),
      _client.query(QueryOptions(
        document: gql(kWeeklyProgress),
        variables: {'weekStart': weekStr},
        fetchPolicy: FetchPolicy.networkOnly,
      )),
    ]);

    final dashResult = results[0];
    final weekResult = results[1];

    if (dashResult.hasException) {
      state = state.copyWith(
        isLoading: false,
        error: () => _extractError(dashResult.exception!),
      );
      return;
    }

    final raw = dashResult.data?['getDashboard']?['tasks'] as List<dynamic>? ?? [];
    final tasks = raw.cast<Map<String, dynamic>>().map(DashboardTask.fromJson).toList();

    List<DayProgress> weekly = const [];
    if (!weekResult.hasException) {
      final rawWeekly = weekResult.data?['weeklyProgress'] as List<dynamic>? ?? [];
      weekly = rawWeekly.cast<Map<String, dynamic>>().map(DayProgress.fromJson).toList();
    }

    state = state.copyWith(isLoading: false, tasks: tasks, weeklyProgress: weekly);
  }

  // ── Date navigation ─────────────────────────────────────────────────────────

  Future<void> goToPreviousDay() =>
      load(date: state.selectedDate.subtract(const Duration(days: 1)));

  Future<void> goToNextDay() =>
      load(date: state.selectedDate.add(const Duration(days: 1)));

  Future<void> goToDate(DateTime date) => load(date: date);

  // ── Optimistic toggle ────────────────────────────────────────────────────────

  Future<void> toggleTask(String taskId) async {
    final index = state.tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final taskSnapshot = state.tasks[index];
    final weeklySnapshot = state.weeklyProgress;
    final optimistic = taskSnapshot.copyWith(isCompleted: !taskSnapshot.isCompleted);

    // Update tasks list
    final optimisticTasks = [...state.tasks]..[index] = optimistic;

    // Update weekly progress for the current date
    final wi = weeklySnapshot.indexWhere((d) => d.date == state.formattedDate);
    final optimisticWeekly = wi == -1
        ? weeklySnapshot
        : [...weeklySnapshot]
          ..[wi] = DayProgress(
              date: weeklySnapshot[wi].date,
              totalTasks: weeklySnapshot[wi].totalTasks,
              completedTasks: (weeklySnapshot[wi].completedTasks +
                      (optimistic.isCompleted ? 1 : -1))
                  .clamp(0, weeklySnapshot[wi].totalTasks),
            );

    state = state.copyWith(tasks: optimisticTasks, weeklyProgress: optimisticWeekly);

    final result = await _client.mutate(
      MutationOptions(
        document: gql(kToggleTask),
        variables: {
          'taskId': taskId,
          'date': state.formattedDate,
        },
      ),
    );

    if (result.hasException) {
      state = state.copyWith(
        tasks: [...state.tasks]..[index] = taskSnapshot,
        weeklyProgress: weeklySnapshot,
        error: () => _extractError(result.exception!),
      );
    }
  }

  // ── Create task ─────────────────────────────────────────────────────────────

  Future<void> createTask({
    required String title,
    required String colorHex,
    String priority = 'medium',
    String category = 'other',
  }) async {
    final result = await _client.mutate(
      MutationOptions(
        document: gql(kCreateTask),
        variables: {
          'title': title,
          'color': colorHex,
          'date': state.formattedDate,
          'priority': priority,
          'category': category,
        },
      ),
    );

    if (result.hasException) {
      throw Exception(_extractError(result.exception!));
    }

    await load();
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  String _extractError(OperationException e) {
    if (e.graphqlErrors.isNotEmpty) return e.graphqlErrors.first.message;
    if (e.linkException != null) return 'Network error — check your connection.';
    return 'Something went wrong.';
  }
}

final dashboardProvider =
    NotifierProvider<DashboardNotifier, DashboardState>(DashboardNotifier.new);
