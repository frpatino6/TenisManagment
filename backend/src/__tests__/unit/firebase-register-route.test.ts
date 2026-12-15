const mockVerifyIdToken = jest.fn<(token: string) => Promise<unknown>>();

jest.mock('../../infrastructure/auth/firebase', () => ({
  __esModule: true,
  default: { auth: () => ({ verifyIdToken: mockVerifyIdToken }) },
}));

jest.mock('../../infrastructure/config', () => ({
  config: { firebase: { enabled: true }, jwtSecret: 'test-jwt-secret' },
}));

jest.mock('../../infrastructure/database/models/AuthUserModel', () => ({
  AuthUserModel: { findOne: jest.fn(), create: jest.fn(), findByIdAndDelete: jest.fn() },
}));

jest.mock('../../infrastructure/database/models/StudentModel', () => ({
  StudentModel: { create: jest.fn() },
}));

jest.mock('../../infrastructure/database/models/ProfessorModel', () => ({
  ProfessorModel: { create: jest.fn(), findOne: jest.fn() },
}));

jest.mock('../../infrastructure/database/models/ProfessorTenantModel', () => ({
  ProfessorTenantModel: { findOne: jest.fn() },
}));

jest.mock('../../infrastructure/services/JwtService', () => ({
  JwtService: jest.fn().mockImplementation(() => ({
    signAccess: () => 'access',
    signRefresh: () => 'refresh',
  })),
}));

jest.mock('../../application/services/TenantService', () => ({ TenantService: jest.fn() }));

jest.mock('../../domain/services/AccessLogService', () => ({
  AccessLogService: { logAccess: jest.fn() },
}));

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import express from 'express';
import request from 'supertest';
import firebaseAuthRoutes from '../../presentation/routes/firebaseAuth';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';

const app = express();
app.use(express.json());
app.use('/api/auth/firebase', firebaseAuthRoutes);

const body = { name: 'Ana', email: 'ana@test.com', phone: '3000000000', role: 'student', firebaseUid: 'uid-1' };

const register = (payload: object) =>
  request(app).post('/api/auth/firebase/register').set('Authorization', 'Bearer good').send(payload);

describe('POST /api/auth/firebase/register', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockVerifyIdToken.mockResolvedValue({ uid: 'uid-1', email: 'ana@test.com' });
    jest.mocked(AuthUserModel.findOne).mockResolvedValue(null);
    jest
      .mocked(AuthUserModel.create)
      .mockImplementation((async (doc: object) => ({ _id: 'user-1', ...doc })) as never);
    jest.mocked(StudentModel.create).mockResolvedValue({ _id: 'student-1' } as never);
    jest.mocked(ProfessorModel.create).mockResolvedValue({ _id: 'professor-1' } as never);
  });

  it('responds 401 without token', async () => {
    const res = await request(app).post('/api/auth/firebase/register').send(body);

    expect(res.status).toBe(401);
    expect(AuthUserModel.create).not.toHaveBeenCalled();
  });

  it('responds 401 with an invalid token', async () => {
    mockVerifyIdToken.mockRejectedValue(new Error('bad'));

    const res = await register(body);

    expect(res.status).toBe(401);
    expect(AuthUserModel.create).not.toHaveBeenCalled();
  });

  it.each(['super_admin', 'tenant_admin'])('responds 400 for role %s', async (role) => {
    const res = await register({ ...body, role });

    expect(res.status).toBe(400);
    expect(AuthUserModel.create).not.toHaveBeenCalled();
  });

  it('responds 403 when firebaseUid differs from the token', async () => {
    const res = await register({ ...body, firebaseUid: 'other' });

    expect(res.status).toBe(403);
    expect(AuthUserModel.create).not.toHaveBeenCalled();
  });

  it('responds 400 when the token has no email', async () => {
    mockVerifyIdToken.mockResolvedValue({ uid: 'uid-1' });

    const res = await register(body);

    expect(res.status).toBe(400);
    expect(AuthUserModel.create).not.toHaveBeenCalled();
  });

  it.each(['student', 'professor'])('registers a %s using uid and email from the token', async (role) => {
    const res = await register({ ...body, role, email: 'victim@test.com' });

    expect(res.status).toBe(201);
    expect(AuthUserModel.create).toHaveBeenCalledWith({
      firebaseUid: 'uid-1',
      email: 'ana@test.com',
      name: 'Ana',
      role,
    });
  });

  describe('linking an existing account by email', () => {
    const existing = () => ({
      _id: 'user-9',
      email: 'ana@test.com',
      role: 'student',
      name: 'Ana',
      firebaseUid: undefined as string | undefined,
      save: jest.fn<() => Promise<void>>().mockResolvedValue(undefined),
    });

    it.each([false, undefined])('responds 403 and does not save the uid when email_verified is %s', async (verified) => {
      mockVerifyIdToken.mockResolvedValue({ uid: 'uid-1', email: 'ana@test.com', email_verified: verified });
      const user = existing();
      jest.mocked(AuthUserModel.findOne).mockResolvedValue(user as never);

      const res = await register(body);

      expect(res.status).toBe(403);
      expect(user.firebaseUid).toBeUndefined();
      expect(user.save).not.toHaveBeenCalled();
    });

    it('links the uid when email_verified is true', async () => {
      mockVerifyIdToken.mockResolvedValue({ uid: 'uid-1', email: 'ana@test.com', email_verified: true });
      const user = existing();
      jest.mocked(AuthUserModel.findOne).mockResolvedValue(user as never);

      const res = await register(body);

      expect(res.status).toBe(200);
      expect(user.firebaseUid).toBe('uid-1');
      expect(user.save).toHaveBeenCalled();
    });
  });
});
