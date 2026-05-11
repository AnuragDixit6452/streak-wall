import 'dotenv/config';
import express from 'express';
import http from 'http';
import cors from 'cors';
import helmet from 'helmet';
import { ApolloServer } from '@apollo/server';
import { expressMiddleware } from '@apollo/server/express4';
import { ApolloServerPluginDrainHttpServer } from '@apollo/server/plugin/drainHttpServer';
import { typeDefs } from './graphql/typeDefs';
import { resolvers } from './graphql/resolvers';
import { apiLimiter, authLimiter } from './middleware/rateLimiter';
import { prisma } from './lib/prisma';
import { logger } from './utils/logger';
import { verifyToken } from './utils/auth';
import type { Request } from 'express';

// ── Context type shared across all resolvers ──────────────────────────────────

export interface GraphQLContext {
  prisma: typeof prisma;
  userId?: string;     // undefined = unauthenticated request
}

// ── JWT extraction ────────────────────────────────────────────────────────────
// Reads the Bearer token from the Authorization header on every request.
// Does NOT throw for missing tokens — unauthenticated requests are allowed
// through so public mutations (register/login) work. Individual resolvers
// call requireAuth() to enforce authentication where needed.

function extractUserId(req: Request): string | undefined {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) return undefined;

  const token = header.slice(7);
  try {
    const payload = verifyToken(token);
    return payload.userId;
  } catch {
    return undefined;  // expired/invalid token → treat as unauthenticated
  }
}

// ── Bootstrap ─────────────────────────────────────────────────────────────────

async function bootstrap() {
  const app = express();
  const httpServer = http.createServer(app);

  // ── Security headers ────────────────────────────────────────────────────────
  app.use(
    helmet({
      crossOriginEmbedderPolicy: false,
      contentSecurityPolicy: process.env.NODE_ENV === 'production' ? undefined : false,
    })
  );

  const allowedOrigins = (process.env.ALLOWED_ORIGINS ?? '').split(',').map((o) => o.trim());

  // ── Body parsing (global — must run before operation-name checks) ───────────
  app.use(express.json({ limit: '1mb' }));

  // ── Health check (no rate limit, used by load balancers) ───────────────────
  app.get('/health', (_req, res) => {
    res.json({ status: 'ok', timestamp: new Date().toISOString() });
  });

  // ── Auth rate limiting — only fires for register/login operations ───────────
  // Body is already parsed above, so operationName is readable here.
  app.use('/graphql', (req, res, next) => {
    const op = (req.body as { operationName?: string } | undefined)?.operationName;
    if (op === 'Register' || op === 'Login') {
      return authLimiter(req, res, next);
    }
    next();
  });

  // ── Apollo Server ───────────────────────────────────────────────────────────
  const server = new ApolloServer<GraphQLContext>({
    typeDefs,
    resolvers,
    plugins: [ApolloServerPluginDrainHttpServer({ httpServer })],
    introspection: process.env.NODE_ENV !== 'production',
    formatError: (formattedError) => {
      // Log every GraphQL error server-side for observability
      logger.error('GraphQL error', {
        message: formattedError.message,
        code: formattedError.extensions?.['code'],
        path: formattedError.path,
      });
      // Never leak stack traces or internal paths to clients in production
      if (process.env.NODE_ENV === 'production') {
        return {
          message: formattedError.message,
          extensions: { code: formattedError.extensions?.['code'] },
        };
      }
      return formattedError;
    },
  });

  await server.start();

  // ── Mount Apollo with per-request middleware ────────────────────────────────
  app.use(
    '/graphql',
    apiLimiter,
    cors<cors.CorsRequest>({
      origin: (origin, callback) => {
        if (!origin || allowedOrigins.includes(origin)) return callback(null, true);
        callback(new Error(`CORS: origin ${origin} not allowed`));
      },
      credentials: true,
    }),
    expressMiddleware(server, {
      context: async ({ req }): Promise<GraphQLContext> => ({
        prisma,
        userId: extractUserId(req),
      }),
    })
  );

  // ── Start ───────────────────────────────────────────────────────────────────
  const PORT = Number(process.env.PORT ?? 4000);
  await new Promise<void>((resolve) => httpServer.listen({ port: PORT }, resolve));
  logger.info(`StreakWall API ready → http://localhost:${PORT}/graphql`);
}

bootstrap().catch((err) => {
  logger.error('Fatal startup error', { err });
  process.exit(1);
});
