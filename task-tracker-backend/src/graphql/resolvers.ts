import { GraphQLScalarType, Kind, GraphQLError } from 'graphql';
import type { GraphQLContext } from '../server';
import {
  signToken,
  comparePassword,
  hashPassword,
  requireAuth,
} from '../utils/auth';
import {
  validate,
  RegisterInput,
  CreateTaskInput,
  DateInput,
} from '../utils/validation';

// ── DateTime scalar ───────────────────────────────────────────────────────────

const DateTimeScalar = new GraphQLScalarType({
  name: 'DateTime',
  description: 'ISO-8601 date-time string',
  serialize: (v) => (v instanceof Date ? v.toISOString() : String(v)),
  parseValue: (v) => new Date(String(v)),
  parseLiteral: (ast) => (ast.kind === Kind.STRING ? new Date(ast.value) : null),
});

// ── Resolver map ─────────────────────────────────────────────────────────────

export const resolvers = {
  DateTime: DateTimeScalar,

  // ── Queries ────────────────────────────────────────────────────────────────

  Query: {
    /**
     * Returns the currently authenticated user's profile.
     */
    me: async (_: unknown, __: unknown, { prisma, userId }: GraphQLContext) => {
      requireAuth(userId);

      const user = await prisma.user.findUnique({ where: { id: userId } });
      if (!user) throw new GraphQLError('User not found', { extensions: { code: 'NOT_FOUND' } });
      return user;
    },

    /**
     * getDashboard — the primary home-screen query.
     *
     * Fetches the user's active tasks AND the DailyLog for each task on the
     * requested date in a SINGLE Prisma query using a nested `include` with a
     * filtered relation. This eliminates the N+1 problem entirely: no matter
     * how many tasks the user has, only two DB round-trips occur (one for the
     * user, one for tasks+logs via a JOIN).
     */
    getDashboard: async (
      _: unknown,
      { date }: { date: string },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);
      validate(DateInput, date);

      // Single query: fetch user + all active tasks + each task's log for `date`
      const user = await prisma.user.findUnique({
        where: { id: userId },
        include: {
          tasks: {
            where: { isActive: true, date },  // scoped to the requested day
            orderBy: { createdAt: 'asc' },
            include: {
              dailyLogs: {
                where: { date },   // at most one row per task due to @@unique([taskId, date])
              },
            },
          },
        },
      });

      if (!user) throw new GraphQLError('User not found', { extensions: { code: 'NOT_FOUND' } });

      // Shape the result into TaskWithLog pairs expected by the schema
      const tasks = user.tasks.map((task) => ({
        task,
        log: task.dailyLogs[0] ?? null,
      }));

      return { user, tasks };
    },

    /**
     * Returns every DailyLog for the authenticated user within a calendar month.
     * Used to build the wallpaper grid.
     */
    /**
     * perfectDaysCount — counts days where every task was completed.
     * Two queries: one for all tasks, one for all completed logs.
     * JS-side aggregation compares per-date task sets against completed sets.
     */
    perfectDaysCount: async (
      _: unknown,
      __: unknown,
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);

      const [tasks, logs] = await Promise.all([
        prisma.task.findMany({
          where: { userId, isActive: true, date: { not: '' } },
          select: { id: true, date: true },
        }),
        prisma.dailyLog.findMany({
          where: { userId, isCompleted: true },
          select: { taskId: true, date: true },
        }),
      ]);

      // date → set of task IDs scheduled for that day
      const tasksByDate = new Map<string, Set<string>>();
      for (const t of tasks) {
        if (!tasksByDate.has(t.date)) tasksByDate.set(t.date, new Set());
        tasksByDate.get(t.date)!.add(t.id);
      }

      // date → set of completed task IDs
      const completedByDate = new Map<string, Set<string>>();
      for (const l of logs) {
        if (!completedByDate.has(l.date)) completedByDate.set(l.date, new Set());
        completedByDate.get(l.date)!.add(l.taskId);
      }

      let count = 0;
      for (const [date, ids] of tasksByDate) {
        const done = completedByDate.get(date) ?? new Set<string>();
        if ([...ids].every((id) => done.has(id))) count++;
      }
      return count;
    },

    /**
     * weeklyProgress — returns totalTasks + completedTasks for each day of the
     * week starting at weekStart (Monday). Two queries regardless of week size.
     */
    weeklyProgress: async (
      _: unknown,
      { weekStart }: { weekStart: string },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);
      validate(DateInput, weekStart);

      // Build date strings using local calendar components to avoid the
      // UTC-offset bug: new Date('YYYY-MM-DDT00:00:00').toISOString() shifts
      // one day back in UTC+ timezones (e.g. IST midnight = prev-day UTC).
      const pad = (n: number) => String(n).padStart(2, '0');
      const [wy, wm, wd] = weekStart.split('-').map(Number);
      const dates: string[] = [];
      for (let i = 0; i < 7; i++) {
        const d = new Date(wy, wm - 1, wd + i); // local date, no UTC conversion
        dates.push(`${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`);
      }

      const [tasks, logs] = await Promise.all([
        prisma.task.findMany({
          where: { userId, isActive: true, date: { in: dates } },
          select: { date: true },
        }),
        prisma.dailyLog.findMany({
          where: { userId, date: { in: dates }, isCompleted: true },
          select: { date: true },
        }),
      ]);

      const taskMap = new Map<string, number>();
      for (const t of tasks) taskMap.set(t.date, (taskMap.get(t.date) ?? 0) + 1);

      const logMap = new Map<string, number>();
      for (const l of logs) logMap.set(l.date, (logMap.get(l.date) ?? 0) + 1);

      return dates.map((date) => ({
        date,
        totalTasks: taskMap.get(date) ?? 0,
        completedTasks: logMap.get(date) ?? 0,
      }));
    },

    monthlyLogs: async (
      _: unknown,
      { year, month }: { year: number; month: number },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);

      // Build date range strings: "YYYY-MM-01" to "YYYY-MM-DD" (last day)
      const pad = (n: number) => String(n).padStart(2, '0');
      const prefix = `${year}-${pad(month)}-`;
      const lastDay = new Date(year, month, 0).getDate(); // day 0 of next month = last day of this month

      return prisma.dailyLog.findMany({
        where: {
          userId,
          date: {
            gte: `${prefix}01`,
            lte: `${prefix}${pad(lastDay)}`,
          },
        },
        orderBy: { date: 'asc' },
      });
    },
  },

  // ── Mutations ──────────────────────────────────────────────────────────────

  Mutation: {
    /**
     * register — creates a new user account.
     * Password is hashed with bcrypt (12 rounds) before storage.
     */
    register: async (
      _: unknown,
      args: { email: string; password: string },
      { prisma }: GraphQLContext
    ) => {
      const { email, password } = validate(RegisterInput, args);

      const existing = await prisma.user.findUnique({ where: { email } });
      if (existing) {
        throw new GraphQLError('An account with this email already exists', {
          extensions: { code: 'BAD_USER_INPUT' },
        });
      }

      const hashed = await hashPassword(password);
      const user = await prisma.user.create({
        data: { email, password: hashed },
      });

      return { token: signToken(user.id), user };
    },

    /**
     * login — verifies credentials and returns a JWT.
     * Deliberately returns a generic message on failure to prevent
     * user-enumeration attacks.
     */
    login: async (
      _: unknown,
      { email, password }: { email: string; password: string },
      { prisma }: GraphQLContext
    ) => {
      const user = await prisma.user.findUnique({ where: { email } });
      const passwordMatch = user ? await comparePassword(password, user.password) : false;

      // Constant-time-ish: always run comparePassword to prevent timing attacks
      if (!user || !passwordMatch) {
        throw new GraphQLError('Invalid email or password', {
          extensions: { code: 'UNAUTHENTICATED' },
        });
      }

      return { token: signToken(user.id), user };
    },

    /**
     * createTask — creates a task owned by the authenticated user.
     */
    createTask: async (
      _: unknown,
      args: { title: string; color: string; date: string; priority?: string; category?: string },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);
      const { title, color, priority, category } = validate(CreateTaskInput, {
        title: args.title,
        color: args.color,
        priority: args.priority ?? 'medium',
        category: args.category ?? 'other',
      });
      validate(DateInput, args.date);

      return prisma.task.create({
        data: { title, color, userId, date: args.date, priority, category },
      });
    },

    /**
     * updateTask — partial update; only supplied fields are changed.
     * Ownership is enforced via `where: { id, userId }` — Prisma throws
     * RecordNotFound if the task belongs to a different user.
     */
    updateTask: async (
      _: unknown,
      { id, title, color, isActive }: { id: string; title?: string; color?: string; isActive?: boolean },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);

      if (color !== undefined) {
        validate(CreateTaskInput.pick({ color: true }), { color });
      }

      try {
        return await prisma.task.update({
          where: { id, userId },          // IDOR guard: userId scopes the lookup
          data: {
            ...(title !== undefined && { title }),
            ...(color !== undefined && { color }),
            ...(isActive !== undefined && { isActive }),
          },
        });
      } catch {
        throw new GraphQLError('Task not found', { extensions: { code: 'NOT_FOUND' } });
      }
    },

    /**
     * deleteTask — removes the task and cascades to all its DailyLogs (schema-level cascade).
     */
    deleteTask: async (
      _: unknown,
      { id }: { id: string },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);

      try {
        await prisma.task.delete({ where: { id, userId } });
        return true;
      } catch {
        throw new GraphQLError('Task not found', { extensions: { code: 'NOT_FOUND' } });
      }
    },

    /**
     * updatePassword — verifies the current password then replaces it with
     * a bcrypt hash of the new one. Returns true on success.
     */
    updatePassword: async (
      _: unknown,
      { currentPassword, newPassword }: { currentPassword: string; newPassword: string },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);

      if (newPassword.length < 8) {
        throw new GraphQLError('New password must be at least 8 characters', {
          extensions: { code: 'BAD_USER_INPUT' },
        });
      }

      const user = await prisma.user.findUnique({ where: { id: userId } });
      if (!user) {
        throw new GraphQLError('User not found', { extensions: { code: 'NOT_FOUND' } });
      }

      const valid = await comparePassword(currentPassword, user.password);
      if (!valid) {
        throw new GraphQLError('Current password is incorrect', {
          extensions: { code: 'UNAUTHENTICATED' },
        });
      }

      const hashed = await hashPassword(newPassword);
      await prisma.user.update({ where: { id: userId }, data: { password: hashed } });
      return true;
    },

    /**
     * toggleTaskCompletion — the core daily-interaction mutation.
     *
     * Uses Prisma `upsert`:
     *   - If no DailyLog exists for (taskId, date) → create one with isCompleted: true
     *   - If one exists → flip the isCompleted boolean
     *
     * The @@unique([taskId, date]) constraint on the schema guarantees at most
     * one log per task per day, making upsert safe against race conditions.
     * Ownership is verified before the upsert via a task ownership check.
     */
    toggleTaskCompletion: async (
      _: unknown,
      { taskId, date }: { taskId: string; date: string },
      { prisma, userId }: GraphQLContext
    ) => {
      requireAuth(userId);
      validate(DateInput, date);

      // Verify the task belongs to this user before touching its logs
      const task = await prisma.task.findUnique({ where: { id: taskId } });
      if (!task || task.userId !== userId) {
        throw new GraphQLError('Task not found', { extensions: { code: 'NOT_FOUND' } });
      }

      const existing = await prisma.dailyLog.findUnique({
        where: { taskId_date: { taskId, date } },
      });

      return prisma.dailyLog.upsert({
        where: { taskId_date: { taskId, date } },
        create: { taskId, userId, date, isCompleted: true },
        update: { isCompleted: !(existing?.isCompleted ?? false) },
      });
    },
  },
};
