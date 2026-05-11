import { gql } from 'graphql-tag';

export const typeDefs = gql`
  scalar DateTime

  # ── User ─────────────────────────────────────────────────────────────────────
  type User {
    id: ID!
    email: String!
    createdAt: DateTime!
    updatedAt: DateTime!
  }

  # ── Task ─────────────────────────────────────────────────────────────────────
  type Task {
    id: ID!
    userId: ID!
    title: String!
    color: String!
    date: String!
    priority: String!
    category: String!
    isActive: Boolean!
    createdAt: DateTime!
    updatedAt: DateTime!
    # Populated only when fetched through getDashboard
    todayLog: DailyLog
  }

  type DayProgress {
    date: String!
    totalTasks: Int!
    completedTasks: Int!
  }

  # ── DailyLog ──────────────────────────────────────────────────────────────────
  type DailyLog {
    id: ID!
    taskId: ID!
    userId: ID!
    date: String!
    isCompleted: Boolean!
    createdAt: DateTime!
    updatedAt: DateTime!
  }

  # ── Auth ──────────────────────────────────────────────────────────────────────
  type AuthPayload {
    token: String!
    user: User!
  }

  # ── Dashboard ─────────────────────────────────────────────────────────────────
  # Single response type that returns everything the home screen needs in one call.
  type DashboardPayload {
    user: User!
    tasks: [TaskWithLog!]!
  }

  # Task enriched with its completion log for a specific date (null = not logged yet).
  type TaskWithLog {
    task: Task!
    log: DailyLog
  }

  # ── Queries ───────────────────────────────────────────────────────────────────
  type Query {
    me: User!
    getDashboard(date: String!): DashboardPayload!
    monthlyLogs(year: Int!, month: Int!): [DailyLog!]!
    weeklyProgress(weekStart: String!): [DayProgress!]!
    perfectDaysCount: Int!
  }

  # ── Mutations ─────────────────────────────────────────────────────────────────
  type Mutation {
    register(email: String!, password: String!): AuthPayload!
    login(email: String!, password: String!): AuthPayload!

    createTask(title: String!, color: String!, date: String!, priority: String, category: String): Task!
    updateTask(id: ID!, title: String, color: String, isActive: Boolean): Task!
    deleteTask(id: ID!): Boolean!

    toggleTaskCompletion(taskId: ID!, date: String!): DailyLog!
    updatePassword(currentPassword: String!, newPassword: String!): Boolean!
  }
`;
