import { z } from 'zod';

const EnvSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(3000),
  MONGO_URI: z.string().min(1).default('mongodb://localhost:27017/tennis_mgmt'),
  MONGO_DB_NAME: z.string().optional(),
  JWT_SECRET: z.string().min(10, 'JWT_SECRET must be at least 10 characters'),
  FIREBASE_PROJECT_ID: z.string().optional(),
  FIREBASE_PRIVATE_KEY: z.string().optional(),
  FIREBASE_CLIENT_EMAIL: z.string().optional(),
  FIREBASE_WEB_API_KEY: z.string().optional(),
  APP_WEB_URL: z.string().url().optional(),
  CORS_ORIGINS: z.string().optional(), // comma-separated
  JSON_LIMIT: z.string().default('1mb'),
  RATE_LIMIT_DISABLED: z.enum(['true', 'false']).default('false'),
  RATE_LIMIT_WINDOW_MS: z.coerce
    .number()
    .int()
    .positive()
    .default(15 * 60 * 1000),
  RATE_LIMIT_MAX: z.coerce.number().int().positive().default(100),
  RATE_LIMIT_AUTH_MAX: z.coerce.number().int().positive().default(20),
  // Email Configuration
  SMTP_HOST: z.string().optional(),
  SMTP_PORT: z.coerce.number().int().positive().optional().default(587),
  SMTP_USER: z.string().optional(),
  SMTP_PASS: z.string().optional(),
  SMTP_FROM: z.string().optional().default('"Tennis Management" <noreply@tennismanagement.com>'),
  // Payments
  WOMPI_CHECKOUT_URL: z.string().url().default('https://checkout.wompi.co/p/'),
  PAYMENT_SECRETS_KEY: z.string().optional(),
  // Internal jobs
  JOBS_SECRET: z.string().min(32, 'JOBS_SECRET must be at least 32 characters').optional(),
});

const parsed = EnvSchema.safeParse(process.env);
if (!parsed.success) {
  const issues = parsed.error.issues.map((i) => `${i.path.join('.')}: ${i.message}`).join('; ');
  throw new Error(`Invalid environment configuration: ${issues}`);
}

const env = parsed.data;

const paymentSecretsKey = env.PAYMENT_SECRETS_KEY?.trim() || undefined;
if (paymentSecretsKey && !isValidPaymentSecretsKey(paymentSecretsKey)) {
  throw new Error(
    'Invalid environment configuration: PAYMENT_SECRETS_KEY debe ser una clave de 32 bytes en hexadecimal o base64',
  );
}

const firebaseEnabled = Boolean(
  env.FIREBASE_PROJECT_ID && env.FIREBASE_PRIVATE_KEY && env.FIREBASE_CLIENT_EMAIL,
);

function isValidPaymentSecretsKey(value: string): boolean {
  if (/^[0-9a-fA-F]{64}$/.test(value)) return true;
  if (Buffer.byteLength(value, 'utf8') === 32) return true;
  if (!/^[A-Za-z0-9+/]+={0,2}$/.test(value)) return false;
  return Buffer.from(value, 'base64').length === 32;
}

export const config = {
  nodeEnv: env.NODE_ENV,
  port: env.PORT,
  mongoUri: env.MONGO_URI,
  mongoDbName: env.MONGO_DB_NAME,
  jwtSecret: env.JWT_SECRET,
  http: {
    corsOrigins:
      env.CORS_ORIGINS?.split(',')
        .map((o) => o.trim())
        .filter(Boolean) ?? [],
    jsonLimit: env.JSON_LIMIT,
    rateLimit: {
      disabled: env.RATE_LIMIT_DISABLED === 'true',
      windowMs: env.RATE_LIMIT_WINDOW_MS,
      max: env.RATE_LIMIT_MAX,
      authMax: env.RATE_LIMIT_AUTH_MAX,
    },
  },
  firebase: {
    enabled: firebaseEnabled,
    projectId: env.FIREBASE_PROJECT_ID,
    privateKey: env.FIREBASE_PRIVATE_KEY,
    clientEmail: env.FIREBASE_CLIENT_EMAIL,
    webApiKey: env.FIREBASE_WEB_API_KEY,
    appWebUrl: env.APP_WEB_URL,
  },
  email: {
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
    user: env.SMTP_USER,
    pass: env.SMTP_PASS,
    from: env.SMTP_FROM,
  },
  payments: {
    secretsKey: paymentSecretsKey,
    wompi: {
      checkoutUrl: env.WOMPI_CHECKOUT_URL,
    },
  },
  jobs: {
    secret: env.JOBS_SECRET,
  },
} as const;

export type AppConfig = typeof config;
