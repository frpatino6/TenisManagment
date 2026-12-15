import { randomBytes } from 'crypto';
import { z } from 'zod';
import admin from '../auth/firebase';
import { config } from '../config';
import {
  PasswordSetupMailer,
  PasswordSetupDisabledError,
  PasswordSetupRateLimitError,
  PasswordSetupSendError,
} from '../../domain/services/PasswordSetupMailer';

const SEND_OOB_CODE_URL = 'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode';

const FirebaseErrorSchema = z.object({
  error: z.object({ message: z.string().optional() }).optional(),
});

export class FirebasePasswordSetupMailer implements PasswordSetupMailer {
  async ensureUser(email: string, displayName: string): Promise<string> {
    if (!config.firebase.enabled) {
      throw new PasswordSetupDisabledError();
    }
    try {
      const existing = await admin.auth().getUserByEmail(email);
      if (!existing.emailVerified) {
        await admin.auth().updateUser(existing.uid, {
          emailVerified: false,
          password: randomBytes(32).toString('hex'),
        });
        await admin.auth().revokeRefreshTokens(existing.uid);
      }
      return existing.uid;
    } catch (error) {
      if ((error as { code?: string }).code !== 'auth/user-not-found') {
        throw new PasswordSetupSendError();
      }
    }
    try {
      const created = await admin.auth().createUser({ email, displayName });
      return created.uid;
    } catch {
      throw new PasswordSetupSendError();
    }
  }

  async sendPasswordSetupEmail(email: string): Promise<void> {
    if (!config.firebase.enabled || !config.firebase.webApiKey || !config.firebase.appWebUrl) {
      throw new PasswordSetupDisabledError();
    }
    let response: Response;
    try {
      response = await fetch(`${SEND_OOB_CODE_URL}?key=${encodeURIComponent(config.firebase.webApiKey)}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'X-Firebase-Locale': 'es' },
        body: JSON.stringify({
          requestType: 'PASSWORD_RESET',
          email,
          continueUrl: config.firebase.appWebUrl,
        }),
      });
    } catch {
      throw new PasswordSetupSendError();
    }
    if (response.ok) {
      return;
    }
    const body = FirebaseErrorSchema.safeParse(await response.json().catch(() => ({})));
    const code = body.success ? body.data.error?.message ?? '' : '';
    if (response.status === 429 || code.startsWith('TOO_MANY_ATTEMPTS')) {
      throw new PasswordSetupRateLimitError();
    }
    throw new PasswordSetupSendError();
  }
}
