import rateLimit, { type Options } from 'express-rate-limit';
import { logger } from '../utils/logger';

const isDev = process.env.NODE_ENV !== 'production';

// In development, skip all rate limiting so Apollo Sandbox introspection
// queries and manual testing don't burn through the window.
const devSkip = () => isDev;

function makeRateLimiter(options: Partial<Options>) {
  return rateLimit({
    standardHeaders: true,   // sends RateLimit-* headers so clients can self-throttle
    legacyHeaders: false,
    skip: devSkip,
    handler: (req, res, _next, options) => {
      logger.warn('Rate limit exceeded', {
        ip: req.ip,
        path: req.path,
        limit: options.max,
        windowMs: options.windowMs,
      });
      res.status(429).json({ error: (options.message as { error: string }).error });
    },
    ...options,
  });
}

// General API limiter — 100 requests per 15-minute window per IP
export const apiLimiter = makeRateLimiter({
  windowMs: 15 * 60 * 1000,
  max: 100,
  message: { error: 'Too many requests, please try again later.' },
});

// Stricter limiter for register/login — prevents brute-force credential attacks
export const authLimiter = makeRateLimiter({
  windowMs: 15 * 60 * 1000,
  max: 10,
  message: { error: 'Too many auth attempts, please try again in 15 minutes.' },
});
