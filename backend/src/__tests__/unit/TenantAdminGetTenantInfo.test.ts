import { describe, it, beforeEach, afterEach, expect, jest } from '@jest/globals';
import { Request, Response } from 'express';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { TenantService } from '../../application/services/TenantService';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';

describe('TenantAdminController - getTenantInfo listedInDirectory', () => {
  let controller: TenantAdminController;
  let res: { status: jest.Mock; json: jest.Mock };

  const mockTenant = (extra: Record<string, unknown>): void => {
    const tenant = {
      _id: { toString: () => 'tenant1' },
      name: 'Club',
      slug: 'club',
      domain: 'club.test',
      config: {},
      isActive: true,
      ...extra,
    };
    jest.spyOn(TenantAdminModel, 'findOne').mockReturnValue({
      populate: jest.fn().mockResolvedValue({ tenantId: tenant } as never),
    } as never);
  };

  const call = async (): Promise<Record<string, unknown>> => {
    const req = { user: { id: 'admin1' } } as unknown as Request;
    await controller.getTenantInfo(req, res as unknown as Response);
    return res.json.mock.calls[0][0] as Record<string, unknown>;
  };

  beforeEach(() => {
    controller = new TenantAdminController({} as unknown as TenantService);
    res = { status: jest.fn(), json: jest.fn() };
    res.status.mockReturnValue(res);
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  it('devuelve false cuando está guardado en false', async () => {
    mockTenant({ listedInDirectory: false });
    expect((await call()).listedInDirectory).toBe(false);
  });

  it('devuelve true cuando está guardado en true', async () => {
    mockTenant({ listedInDirectory: true });
    expect((await call()).listedInDirectory).toBe(true);
  });

  it('devuelve true cuando el campo está ausente', async () => {
    mockTenant({});
    expect((await call()).listedInDirectory).toBe(true);
  });
});
