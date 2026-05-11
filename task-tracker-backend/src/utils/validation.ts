import { z } from 'zod';
import { GraphQLError } from 'graphql';

export const RegisterInput = z.object({
  email: z.email('Invalid email address'),
  password: z.string().min(8, 'Password must be at least 8 characters'),
});

export const CreateTaskInput = z.object({
  title: z.string().min(1, 'Title cannot be empty').max(100, 'Title too long'),
  color: z
    .string()
    .regex(/^#[0-9A-Fa-f]{6}$/, 'Color must be a valid hex code e.g. #FF5733'),
  priority: z.enum(['low', 'medium', 'high']).default('medium'),
  category: z.enum(['physical', 'mental', 'work', 'other']).default('other'),
});

export const DateInput = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be in YYYY-MM-DD format');

// Wrap Zod parse so validation failures surface as GraphQL USER_INPUT errors.
export function validate<T>(schema: z.ZodType<T>, data: unknown): T {
  const result = schema.safeParse(data);
  if (!result.success) {
    const message = result.error.issues.map((i) => i.message).join('; ');
    throw new GraphQLError(message, {
      extensions: { code: 'BAD_USER_INPUT' },
    });
  }
  return result.data;
}
