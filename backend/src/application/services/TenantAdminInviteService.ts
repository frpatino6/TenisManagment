import { Types } from 'mongoose';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { FirebasePasswordSetupMailer } from '../../infrastructure/services/FirebasePasswordSetupMailer';
import { Logger } from '../../infrastructure/services/Logger';
import {
  PasswordSetupMailer,
  PasswordSetupRateLimitError,
} from '../../domain/services/PasswordSetupMailer';

const logger = new Logger({ module: 'TenantAdminInviteService' });

const RESEND_WINDOW_MS = 60_000;

export type WelcomeEmailStatus = 'sent' | 'failed';

export class TenantInviteNotFoundError extends Error {
  constructor(message = 'Club o admin no encontrado') {
    super(message);
    this.name = 'TenantInviteNotFoundError';
  }
}

export class TenantInviteInactiveError extends Error {
  constructor() {
    super('El club está inactivo');
    this.name = 'TenantInviteInactiveError';
  }
}

export class TenantInviteThrottledError extends PasswordSetupRateLimitError {
  constructor() {
    super('Solo se permite un envío por club cada 60 segundos');
    this.name = 'TenantInviteThrottledError';
  }
}

export class TenantAdminInviteService {
  private readonly lastSentAt = new Map<string, number>();

  constructor(private readonly mailer: PasswordSetupMailer = new FirebasePasswordSetupMailer()) {}

  async sendWelcomeToNewAdmin(adminUserId: string, tenantId: string): Promise<WelcomeEmailStatus> {
    try {
      const admin = await AuthUserModel.findById(adminUserId);
      if (!admin) {
        return 'failed';
      }
      await this.deliver(admin._id, admin.email, admin.name ?? admin.email);
      this.lastSentAt.set(tenantId, Date.now());
      return 'sent';
    } catch (error) {
      logger.error('Error enviando correo de bienvenida al admin del club', {
        tenantId,
        error: (error as Error).message,
      });
      return 'failed';
    }
  }

  async resendWelcome(tenantId: string): Promise<{ email: string }> {
    const tenant = await TenantModel.findById(tenantId);
    if (!tenant) {
      throw new TenantInviteNotFoundError();
    }
    const tenantAdmin = await TenantAdminModel.findOne({ tenantId: tenant._id, isActive: true });
    const admin = tenantAdmin ? await AuthUserModel.findById(tenantAdmin.adminUserId) : null;
    if (!admin) {
      throw new TenantInviteNotFoundError();
    }
    if (!tenant.isActive) {
      throw new TenantInviteInactiveError();
    }
    const last = this.lastSentAt.get(tenantId);
    if (last !== undefined && Date.now() - last < RESEND_WINDOW_MS) {
      throw new TenantInviteThrottledError();
    }
    await this.deliver(admin._id, admin.email, admin.name ?? admin.email);
    this.lastSentAt.set(tenantId, Date.now());
    return { email: admin.email };
  }

  private async deliver(userId: Types.ObjectId, email: string, name: string): Promise<void> {
    const uid = await this.mailer.ensureUser(email, name);
    await AuthUserModel.updateOne({ _id: userId }, { $set: { firebaseUid: uid } });
    await this.mailer.sendPasswordSetupEmail(email);
  }
}
