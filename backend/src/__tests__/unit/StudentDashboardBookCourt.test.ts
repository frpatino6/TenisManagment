/**
 * Tests unitarios de StudentDashboardController.bookCourt: rama de membresia al club
 */

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import type { Response } from 'express';
import { StudentDashboardController } from '../../application/controllers/StudentDashboardController';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';

const mockAddStudentToTenant = jest.fn<(studentId: string, tenantId: string) => Promise<void>>();
const mockIsStudentMember = jest.fn<(studentId: string, tenantId: string) => Promise<boolean>>();

jest.mock('../../application/services/TenantService', () => ({
  TenantService: jest.fn().mockImplementation(() => ({
    addStudentToTenant: mockAddStudentToTenant,
    isStudentMember: mockIsStudentMember,
  })),
}));

jest.mock('../../infrastructure/database/models/StudentModel', () => ({
  StudentModel: { findById: jest.fn(), findOne: jest.fn() },
}));

jest.mock('../../infrastructure/database/models/CourtModel', () => ({
  CourtModel: { findById: jest.fn() },
}));

jest.mock('../../infrastructure/database/models/AuthUserModel', () => ({
  AuthUserModel: { findOne: jest.fn() },
}));

jest.mock('../../application/services/BookingService', () => ({
  BookingService: jest.fn().mockImplementation(() => ({ createBooking: jest.fn() })),
}));

jest.mock('../../application/services/BalanceService', () => ({
  BalanceService: jest.fn().mockImplementation(() => ({})),
}));

jest.mock('../../application/services/ScheduleValidationService', () => ({
  ScheduleValidationService: jest.fn().mockImplementation(() => ({})),
}));

type BookCourtRequest = Parameters<StudentDashboardController['bookCourt']>[0];

const TENANT_ID = 'tenant-1';
const STUDENT_ID = 'student-1';
const SAME_INSTANT = '2026-01-01T10:00:00.000Z';

const buildRequest = (role: string): BookCourtRequest =>
  ({
    user: { uid: 'firebase-uid', role },
    tenantId: TENANT_ID,
    body: {
      courtId: 'court-1',
      startTime: SAME_INSTANT,
      endTime: SAME_INSTANT,
      price: 100,
      studentId: STUDENT_ID,
    },
  }) as unknown as BookCourtRequest;

const buildResponse = () => {
  const res = { status: jest.fn(), json: jest.fn() };
  res.status.mockReturnValue(res);
  res.json.mockReturnValue(res);
  return res;
};

describe('StudentDashboardController', () => {
  let controller: StudentDashboardController;

  beforeEach(() => {
    jest.clearAllMocks();
    controller = new StudentDashboardController();

    const student = { _id: STUDENT_ID };
    (StudentModel.findById as jest.Mock).mockResolvedValue(student as never);
    (StudentModel.findOne as jest.Mock).mockResolvedValue(student as never);
    (AuthUserModel.findOne as jest.Mock).mockResolvedValue({ _id: 'auth-1' } as never);
    (CourtModel.findById as jest.Mock).mockResolvedValue({
      isActive: true,
      tenantId: TENANT_ID,
    } as never);
    mockAddStudentToTenant.mockResolvedValue(undefined);
    mockIsStudentMember.mockResolvedValue(false);
  });

  describe('bookCourt', () => {
    it('lets a tenant_admin book for a non-member student and adds the student to the tenant', async () => {
      const res = buildResponse();

      await controller.bookCourt(buildRequest('tenant_admin'), res as unknown as Response);

      expect(mockAddStudentToTenant).toHaveBeenCalledWith(STUDENT_ID, TENANT_ID);
      expect(mockIsStudentMember).not.toHaveBeenCalled();
      expect(res.status).not.toHaveBeenCalledWith(403);
    });

    it('rejects a non-member student with 403 and does not add them to the tenant', async () => {
      const res = buildResponse();

      await controller.bookCourt(buildRequest('student'), res as unknown as Response);

      expect(res.status).toHaveBeenCalledWith(403);
      expect(res.json).toHaveBeenCalledWith({
        success: false,
        message: 'No perteneces a este club',
      });
      expect(mockAddStudentToTenant).not.toHaveBeenCalled();
    });
  });
});
