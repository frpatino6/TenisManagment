import { describe, it, expect, jest, afterEach } from '@jest/globals';
import { Request, Response } from 'express';
import { StudentDashboardController } from '../../application/controllers/StudentDashboardController';
import { TenantService } from '../../application/services/TenantService';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';

describe('join a club by code', () => {
  const controller = new StudentDashboardController();

  const join = async (code?: string) => {
    jest.spyOn(AuthUserModel, 'findOne').mockResolvedValue({ _id: 'auth' } as never);
    jest.spyOn(StudentModel, 'findOne').mockResolvedValue({ _id: 'student' } as never);
    const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };
    await controller.joinTenantByCode(
      { user: { uid: 'uid' }, body: { code } } as unknown as Request,
      res as unknown as Response,
    );
    return res;
  };

  afterEach(() => jest.restoreAllMocks());

  it('links the student with a valid code', async () => {
    jest.spyOn(TenantModel, 'findOne').mockResolvedValue({ _id: 'club', name: 'Club' } as never);
    const link = jest
      .spyOn(TenantService.prototype, 'addStudentToTenant')
      .mockResolvedValue({} as never);

    const res = await join(' abcd2345 ');

    expect(TenantModel.findOne).toHaveBeenCalledWith({ joinCode: 'ABCD2345', isActive: true });
    expect(link).toHaveBeenCalledWith('student', 'club');
    expect(res.json).toHaveBeenCalledWith({ success: true, data: { id: 'club', name: 'Club' } });
  });

  it.each([['invalid', 'NOPE'], ['missing', undefined]])('responds 403 for %s code', async (_c, code) => {
    jest.spyOn(TenantModel, 'findOne').mockResolvedValue(null as never);
    const link = jest.spyOn(TenantService.prototype, 'addStudentToTenant');

    const res = await join(code);

    expect(res.status).toHaveBeenCalledWith(403);
    expect(link).not.toHaveBeenCalled();
  });
});
