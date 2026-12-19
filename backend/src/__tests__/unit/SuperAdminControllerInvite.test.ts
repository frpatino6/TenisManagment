import { RecordAuditUseCase } from '../../application/use-cases/OwnerPanelUseCases';
/**
 * Unit Tests for SuperAdminController (alta con correo de bienvenida y reenvío)
 * Spec 002 tarea 3
 */

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { Request, Response } from 'express';
import { SuperAdminController } from '../../application/controllers/SuperAdminController';
import {
  TenantAdminInviteService,
  TenantInviteNotFoundError,
  TenantInviteInactiveError,
  TenantInviteThrottledError,
} from '../../application/services/TenantAdminInviteService';
import { TenantService } from '../../application/services/TenantService';
import {
  PasswordSetupDisabledError,
  PasswordSetupSendError,
} from '../../domain/services/PasswordSetupMailer';

describe('SuperAdminController invitaciones', () => {
  let tenantService: { createTenant: jest.Mock };
  let inviteService: { sendWelcomeToNewAdmin: jest.Mock; resendWelcome: jest.Mock };
  let controller: SuperAdminController;
  let res: Response;
  const tenantDoc = {
    _id: { toString: () => 'tenant-1' },
    adminUserId: { toString: () => 'admin-1' },
    name: 'Club',
    slug: 'club',
    domain: undefined,
    isActive: true,
    createdAt: new Date(),
  };
  const validId = 'a'.repeat(24);

  const reqWith = (data: Partial<Request>): Request =>
    ({ user: { id: 'sa-1', role: 'super_admin' }, params: {}, body: {}, ...data }) as unknown as Request;

  beforeEach(() => {
    tenantService = { createTenant: jest.fn().mockResolvedValue(tenantDoc as never) };
    inviteService = {
      sendWelcomeToNewAdmin: jest.fn().mockResolvedValue('sent' as never),
      resendWelcome: jest.fn().mockResolvedValue({ email: 'admin@club.com' } as never),
    };
    controller = new SuperAdminController(
      tenantService as unknown as TenantService,
      inviteService as unknown as TenantAdminInviteService,
      { execute: jest.fn().mockResolvedValue(undefined) } as unknown as RecordAuditUseCase,
    );
    res = { status: jest.fn().mockReturnThis(), json: jest.fn().mockReturnThis() } as unknown as Response;
  });

  describe('createTenant', () => {
    const body = { name: 'Club', adminEmail: 'ADMIN@Club.com', adminName: 'Admin' };

    it('crea el club y envía el correo de bienvenida', async () => {
      await controller.createTenant(reqWith({ body }), res);

      expect(tenantService.createTenant).toHaveBeenCalledWith(
        expect.objectContaining({ adminEmail: 'admin@club.com' }),
        'sa-1',
      );
      expect(inviteService.sendWelcomeToNewAdmin).toHaveBeenCalledWith('admin-1', 'tenant-1');
      expect(res.status).toHaveBeenCalledWith(201);
      expect(res.json).toHaveBeenCalledWith(expect.objectContaining({ welcomeEmail: 'sent' }));
    });

    it('responde 201 con welcomeEmail failed si el envío falla', async () => {
      inviteService.sendWelcomeToNewAdmin.mockResolvedValue('failed' as never);

      await controller.createTenant(reqWith({ body }), res);

      expect(res.status).toHaveBeenCalledWith(201);
      expect(res.json).toHaveBeenCalledWith(expect.objectContaining({ welcomeEmail: 'failed' }));
    });

    it('responde 400 con cuerpo inválido', async () => {
      await controller.createTenant(reqWith({ body: { name: 'Club', adminEmail: 'no-correo', adminName: 'Admin' } }), res);

      expect(res.status).toHaveBeenCalledWith(400);
      expect(tenantService.createTenant).not.toHaveBeenCalled();
    });
  });

  describe('resendAdminInvite', () => {
    it('reenvía el correo y responde 200', async () => {
      await controller.resendAdminInvite(reqWith({ params: { id: validId } }), res);

      expect(inviteService.resendWelcome).toHaveBeenCalledWith(validId);
      expect(res.json).toHaveBeenCalledWith({ message: 'Correo enviado', email: 'admin@club.com' });
    });

    it('responde 400 con id inválido', async () => {
      await controller.resendAdminInvite(reqWith({ params: { id: 'x' } }), res);

      expect(res.status).toHaveBeenCalledWith(400);
      expect(inviteService.resendWelcome).not.toHaveBeenCalled();
    });

    it.each([
      ['404', new TenantInviteNotFoundError(), 404],
      ['409', new TenantInviteInactiveError(), 409],
      ['429', new TenantInviteThrottledError(), 429],
      ['502', new PasswordSetupSendError(), 502],
      ['503', new PasswordSetupDisabledError(), 503],
    ])('mapea el error a %s', async (_label, error, status) => {
      inviteService.resendWelcome.mockRejectedValue(error as never);

      await controller.resendAdminInvite(reqWith({ params: { id: validId } }), res);

      expect(res.status).toHaveBeenCalledWith(status);
    });
  });
});
