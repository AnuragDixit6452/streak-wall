// All GraphQL documents used by the dashboard feature.
// Kept as raw strings so gql() can parse them at runtime.

const kGetDashboard = r'''
  query GetDashboard($date: String!) {
    getDashboard(date: $date) {
      user {
        id
        email
      }
      tasks {
        task {
          id
          title
          color
          date
          priority
          category
          isActive
        }
        log {
          id
          isCompleted
          date
        }
      }
    }
  }
''';

const kToggleTask = r'''
  mutation ToggleTaskCompletion($taskId: ID!, $date: String!) {
    toggleTaskCompletion(taskId: $taskId, date: $date) {
      id
      isCompleted
      date
    }
  }
''';

const kCreateTask = r'''
  mutation CreateTask(
    $title: String!
    $color: String!
    $date: String!
    $priority: String
    $category: String
  ) {
    createTask(
      title: $title
      color: $color
      date: $date
      priority: $priority
      category: $category
    ) {
      id
      title
      color
      date
      priority
      category
      isActive
      createdAt
    }
  }
''';

const kWeeklyProgress = r'''
  query WeeklyProgress($weekStart: String!) {
    weeklyProgress(weekStart: $weekStart) {
      date
      totalTasks
      completedTasks
    }
  }
''';

const kPerfectDaysCount = r'''
  query PerfectDaysCount {
    perfectDaysCount
  }
''';

const kUpdatePassword = r'''
  mutation UpdatePassword($currentPassword: String!, $newPassword: String!) {
    updatePassword(currentPassword: $currentPassword, newPassword: $newPassword)
  }
''';
