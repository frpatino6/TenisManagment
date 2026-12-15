import { describe, it, expect, jest, beforeEach, afterEach } from '@jest/globals';
import { Request, Response } from 'express';
import { Types } from 'mongoose';
import { ProfessorDashboardController } from '../../application/controllers/ProfessorDashboardController';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';

const actions = [
  'deleteSchedule',
  'blockSchedule',
  'unblockSchedule',
  'completeClass',
  'cancelBooking',
] as const;

describe('professor schedule ownership', () => {
  const controller = new ProfessorDashboardController();
  const professorId = new Types.ObjectId();
  const tenantId = new Types.ObjectId();
  const save = jest.fn();

  const run = async (action: (typeof actions)[number], owner: Types.ObjectId, club: Types.ObjectId) => {
    jest
      .spyOn(ScheduleModel, 'findById')
      .mockResolvedValue({ professorId: owner, tenantId: club, save } as never);
    const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };
    await controller[action](
      {
        user: { uid: 'uid' },
        params: { scheduleId: 'schedule-1' },
        body: {},
        tenantId: tenantId.toString(),
      } as unknown as Request,
      res as unknown as Response,
    );
    return res;
  };

  let remove: jest.SpiedFunction<typeof ScheduleModel.findByIdAndDelete>;

  beforeEach(() => {
    jest.spyOn(AuthUserModel, 'findOne').mockResolvedValue({ _id: 'auth' } as never);
    jest.spyOn(ProfessorModel, 'findOne').mockResolvedValue({ _id: professorId } as never);
    remove = jest.spyOn(ScheduleModel, 'findByIdAndDelete').mockResolvedValue(null as never);
  });

  afterEach(() => {
    jest.restoreAllMocks();
    save.mockClear();
  });

  it.each(actions)('%s responds 403 for another professor', async (action) => {
    const res = await run(action, new Types.ObjectId(), tenantId);

    expect(res.status).toHaveBeenCalledWith(403);
    expect(save).not.toHaveBeenCalled();
    expect(remove).not.toHaveBeenCalled();
  });

  it.each(actions)('%s responds 403 for another club', async (action) => {
    const res = await run(action, professorId, new Types.ObjectId());

    expect(res.status).toHaveBeenCalledWith(403);
    expect(save).not.toHaveBeenCalled();
    expect(remove).not.toHaveBeenCalled();
  });

  it.each([
    ['an active club', { isActive: true }, 1],
    ['a foreign club', null, 0],
  ])('without club header, owner deleting in %s', async (_case, link, deletions) => {
    jest.spyOn(ProfessorTenantModel, 'findOne').mockResolvedValue(link as never);
    jest
      .spyOn(ScheduleModel, 'findById')
      .mockResolvedValue({ professorId, tenantId } as never);

    await controller.deleteSchedule(
      { user: { uid: 'uid' }, params: { scheduleId: 'schedule-1' } } as unknown as Request,
      { status: jest.fn().mockReturnThis(), json: jest.fn() } as unknown as Response,
    );

    expect(remove).toHaveBeenCalledTimes(deletions);
  });

  it('lets the owner delete', async () => {
    await run('deleteSchedule', professorId, tenantId);

    expect(remove).toHaveBeenCalledWith('schedule-1');
  });
});
