/**
 * Unit Tests for TenantAdminInviteService
 * Spec 002 tarea 3: correo de bienvenida y reenvío al admin del club
 */

import { describe, it, beforeAll, beforeEach, afterAll, expect, jest } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';
import {
  TenantAdminInviteService,
  TenantInviteNotFoundError,
  TenantInviteInactiveError,
  TenantInviteThrottledError,
} from '../../application/services/TenantAdminInviteService';
import { PasswordSetupMailer, PasswordSetupSendError } from '../../domain/services/PasswordSetupMailer';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';

describe('TenantAdminInviteService', () => {
  let mongo: MongoMemoryServer;
  let mailer: jest.Mocked<PasswordSetupMailer>;
  let service: TenantAdminInviteService;
  let adminId: string;
  let tenantId: string;

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  beforeEach(async () => {
    await TenantModel.deleteMany({});
    await TenantAdminModel.deleteMany({});
    await AuthUserModel.deleteMany({});
    mailer = {
      ensureUser: jest.fn<PasswordSetupMailer['ensureUser']>().mockResolvedValue('uid-1'),
      sendPasswordSetupEmail: jest.fn<PasswordSetupMailer['sendPasswordSetupEmail']>().mockResolvedValue(undefined),
    };
    service = new TenantAdminInviteService(mailer);
    const admin = await AuthUserModel.create({ email: 'admin@club.com', name: 'Admin', role: 'tenant_admin' });
    const tenant = await TenantModel.create({ name: 'Club', slug: 'club', adminUserId: admin._id, isActive: true });
    await TenantAdminModel.create({ tenantId: tenant._id, adminUserId: admin._id, isActive: true });
    adminId = admin._id.toString();
    tenantId = tenant._id.toString();
  });

  describe('sendWelcomeToNewAdmin', () => {
    it('crea el usuario Firebase, guarda el uid y envía el correo', async () => {
      const result = await service.sendWelcomeToNewAdmin(adminId, tenantId);

      expect(result).toBe('sent');
      expect(mailer.ensureUser).toHaveBeenCalledWith('admin@club.com', 'Admin');
      expect(mailer.sendPasswordSetupEmail).toHaveBeenCalledWith('admin@club.com');
      const saved = await AuthUserModel.findById(adminId);
      expect(saved?.firebaseUid).toBe('uid-1');
    });

    it('devuelve failed sin lanzar si el envío falla', async () => {
      mailer.sendPasswordSetupEmail.mockRejectedValue(new PasswordSetupSendError());

      await expect(service.sendWelcomeToNewAdmin(adminId, tenantId)).resolves.toBe('failed');
    });
  });

  describe('resendWelcome', () => {
    it('reenvía el correo al admin del club', async () => {
      const result = await service.resendWelcome(tenantId);

      expect(result).toEqual({ email: 'admin@club.com' });
      expect(mailer.sendPasswordSetupEmail).toHaveBeenCalledTimes(1);
    });

    it('lanza not found si el club no existe', async () => {
      await expect(service.resendWelcome(new mongoose.Types.ObjectId().toString())).rejects.toBeInstanceOf(
        TenantInviteNotFoundError,
      );
    });

    it('lanza not found si el club no tiene admin', async () => {
      await TenantAdminModel.deleteMany({});

      await expect(service.resendWelcome(tenantId)).rejects.toBeInstanceOf(TenantInviteNotFoundError);
    });

    it('lanza conflicto si el club está inactivo', async () => {
      await TenantModel.updateOne({ _id: tenantId }, { isActive: false });

      await expect(service.resendWelcome(tenantId)).rejects.toBeInstanceOf(TenantInviteInactiveError);
    });

    it('limita a un envío por club cada 60 segundos', async () => {
      await service.resendWelcome(tenantId);

      await expect(service.resendWelcome(tenantId)).rejects.toBeInstanceOf(TenantInviteThrottledError);
      expect(mailer.sendPasswordSetupEmail).toHaveBeenCalledTimes(1);
    });

    it('propaga el error si Firebase no puede enviar', async () => {
      mailer.sendPasswordSetupEmail.mockRejectedValue(new PasswordSetupSendError());

      await expect(service.resendWelcome(tenantId)).rejects.toBeInstanceOf(PasswordSetupSendError);
    });
  });
});
