# StreakWall

A full-stack daily habit tracker with animated progress rings, weekly streak visualization, and secure user authentication. Built with Flutter (mobile client) and a Node.js/GraphQL backend.

---

## Screenshots

> <img width="434" height="896" alt="image" src="https://github.com/user-attachments/assets/b03488c7-ef77-49cd-810a-c3eb1e4fced1" />
> <img width="435" height="896" alt="image" src="https://github.com/user-attachments/assets/cfbc0b23-74bb-4092-a354-dc9ace811d41" />



---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile | Flutter 3.x · Dart 3.7+ |
| State Management | Riverpod v2 |
| GraphQL Client | graphql_flutter v5 |
| Backend | Node.js · TypeScript · Apollo Server v4 · Express |
| Database | PostgreSQL |
| ORM | Prisma v7 (WASM engine + `@prisma/adapter-pg`) |
| Auth | JWT (jsonwebtoken) · bcrypt |
| Security | helmet · cors · express-rate-limit |
| Logging | Winston |
| Validation | Zod |

---

## Project Structure

```
task-tracker/
├── task-tracker-backend/     # Node.js / GraphQL API
│   ├── prisma/
│   │   └── schema.prisma
│   ├── src/
│   │   ├── graphql/
│   │   │   ├── typeDefs.ts
│   │   │   └── resolvers.ts
│   │   ├── middleware/
│   │   │   └── rateLimiter.ts
│   │   ├── utils/
│   │   │   ├── auth.ts
│   │   │   └── validation.ts
│   │   └── server.ts
│   ├── prisma.config.ts
│   ├── package.json
│   └── tsconfig.json
│
└── task-tracker-app/
    └── streak_wall/          # Flutter application
        ├── lib/
        │   ├── app/
        │   │   └── app_theme.dart
        │   ├── core/
        │   │   ├── graphql/
        │   │   └── storage/
        │   └── features/
        │       ├── auth/
        │       ├── dashboard/
        │       ├── navigation/
        │       ├── profile/
        │       └── stats/
        └── pubspec.yaml
```

---

## Prerequisites

Make sure the following are installed before you begin:

- [Node.js](https://nodejs.org/) v18 or later
- [npm](https://www.npmjs.com/) v9 or later
- [PostgreSQL](https://www.postgresql.org/) v14 or later (running locally or via a cloud provider)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) v3.x (Dart 3.7+)
- An Android emulator, iOS simulator, or physical device

---

## 1 — Backend Setup

### 1.1 Install dependencies

```bash
cd task-tracker-backend
npm install
```

### 1.2 Configure environment variables

Create a `.env` file in `task-tracker-backend/`:

```env
DATABASE_URL="postgresql://USER:PASSWORD@localhost:5432/streakwall"
JWT_SECRET="your-super-secret-jwt-key-min-32-chars"
PORT=4000
NODE_ENV=development
ALLOWED_ORIGINS="http://localhost:3000"
```

Replace `USER`, `PASSWORD`, and `streakwall` with your PostgreSQL credentials and desired database name.

### 1.3 Create the database

Make sure PostgreSQL is running, then create the database:

```bash
psql -U postgres -c "CREATE DATABASE streakwall;"
```

### 1.4 Push the schema and generate the Prisma client

```bash
npx prisma db push
npx prisma generate
```

`db push` creates all tables directly from `schema.prisma`. No migration files are needed for a fresh setup.

### 1.5 Start the development server

```bash
npm run dev
```

The API will be available at `http://localhost:4000/graphql`.

To verify it is running, open that URL in a browser — Apollo Sandbox will load.

---

## 2 — Flutter App Setup

### 2.1 Install dependencies

```bash
cd task-tracker-app/streak_wall
flutter pub get
```

### 2.2 Configure the GraphQL endpoint

Open `lib/core/graphql/graphql_service.dart` and set the backend URL to match your machine's IP address (use your LAN IP, not `localhost`, when running on a physical device):

```dart
// For emulator
const _graphqlEndpoint = 'http://10.0.2.2:4000/graphql';

// For physical device (replace with your machine's LAN IP)
const _graphqlEndpoint = 'http://192.168.x.x:4000/graphql';
```

### 2.3 Run the app

```bash
flutter run
```

Or select a device in VS Code / Android Studio and press **Run**.

---

## 3 — Database Schema Overview

```
User
 └── Task      (userId, title, color, date, priority, category)
      └── DailyLog  (taskId, userId, date, isCompleted)
```

Key constraints:
- `DailyLog @@unique([taskId, date])` — one log per task per day, safe for upsert
- Tasks are date-scoped (`Task.date`) — a task created on May 11 only appears on May 11's dashboard
- Cascading deletes: removing a `Task` removes all its `DailyLog` rows

---

## 4 — Available Scripts (Backend)

| Script | Description |
|---|---|
| `npm run dev` | Start with nodemon (hot-reload on `.ts` changes) |
| `npm run build` | Compile TypeScript to `dist/` |
| `npm start` | Run the compiled production build |
| `npm run prisma:generate` | Regenerate the Prisma client after schema changes |
| `npm run prisma:migrate` | Create and run a migration (production workflow) |
| `npm run prisma:studio` | Open Prisma Studio at `http://localhost:5555` |

> **Important:** After any change to `prisma/schema.prisma`, run `npx prisma db push && npx prisma generate`, then restart the backend server so it loads the updated client.

---

## 5 — GraphQL API Reference

### Queries

| Query | Auth | Description |
|---|---|---|
| `me` | ✅ | Returns the authenticated user's profile |
| `getDashboard(date)` | ✅ | Returns tasks + completion logs for a specific date |
| `weeklyProgress(weekStart)` | ✅ | Returns totalTasks + completedTasks for 7 days from weekStart (Monday) |
| `perfectDaysCount` | ✅ | Counts days where every task was completed |
| `monthlyLogs(year, month)` | ✅ | Returns all DailyLogs within a calendar month |

### Mutations

| Mutation | Auth | Description |
|---|---|---|
| `register(email, password)` | ❌ | Creates a new user and returns a JWT |
| `login(email, password)` | ❌ | Verifies credentials and returns a JWT |
| `createTask(title, color, date, priority?, category?)` | ✅ | Creates a task for a specific date |
| `toggleTaskCompletion(taskId, date)` | ✅ | Creates or flips the DailyLog for a task on a date |
| `updateTask(id, title?, color?, isActive?)` | ✅ | Partially updates a task |
| `deleteTask(id)` | ✅ | Deletes a task and all its logs |
| `updatePassword(currentPassword, newPassword)` | ✅ | Verifies and replaces the user's password |

Authenticated routes require an `Authorization: Bearer <token>` header.

---

## 6 — Key Features

- **Optimistic UI** — task rings animate instantly on tap; the server mutation runs in the background and rolls back on failure
- **Date-scoped tasks** — tasks belong to a specific day; navigating to a past day is read-only
- **Master progress ring** — large animated ring (neonCyan → neonGreen gradient) showing the day's completion percentage
- **Weekly continuity strip** — 7 mini rings showing completion rate per day for the current week
- **Priority & category** — tasks carry a priority level (Low / Medium / High) and category (Physical / Mental / Work / Other)
- **Secure session management** — JWT persisted in device Keychain (iOS) / Keystore (Android) via `flutter_secure_storage`; verified against the backend on cold launch

---

## 7 — Environment Variables Reference

| Variable | Required | Description |
|---|---|---|
| `DATABASE_URL` | ✅ | PostgreSQL connection string |
| `JWT_SECRET` | ✅ | Secret used to sign and verify JWTs (min 32 chars recommended) |
| `PORT` | ❌ | Server port (default: `4000`) |
| `NODE_ENV` | ❌ | `development` disables rate limiting for easier local testing |
| `ALLOWED_ORIGINS` | ❌ | Comma-separated CORS origins (default: `*` in development) |

---

## 8 — Common Issues

**`prisma generate` ran but server still throws "Unknown argument"**
The running server loaded the old Prisma client before you regenerated it. Stop and restart the backend with `npm run dev`.

**Flutter app cannot reach the backend on a physical device**
Use your machine's LAN IP address (e.g. `192.168.1.x`) instead of `localhost` in `graphql_service.dart`. Both the device and the machine must be on the same Wi-Fi network.

**`DATABASE_URL` not found / Prisma config error**
Ensure your `.env` file is in `task-tracker-backend/` (not the project root) and that `dotenv/config` is loaded before any Prisma imports.

**Weekly strip dates appear one day behind**
This is a UTC-offset bug in older versions — make sure you are on the latest commit, which uses `new Date(year, month - 1, day + i)` (local calendar) instead of `toISOString()`.

---

## License

MIT
