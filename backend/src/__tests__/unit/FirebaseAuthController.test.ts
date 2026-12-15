/**
 * Tests unitarios para FirebaseAuthController
 * TS-015: Testing de Autenticación Firebase
 */

const mockVerifyIdToken = jest.fn();
const mockAuthInstance = {
  verifyIdToken: mockVerifyIdToken,
};
const mockAuth = jest.fn(() => mockAuthInstance);

jest.mock('../../infrastructure/auth/firebase', () => {
  const mockVerifyIdToken = jest.fn();
  const mockAuthInstance = {
    verifyIdToken: mockVerifyIdToken,
  };
  const mockAuth = jest.fn(() => mockAuthInstance);
  return {
    __esModule: true,
    default: {
      auth: mockAuth,
    },
  };
});

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { Request, Response } from 'express';
import { FirebaseAuthController } from '../../application/controllers/FirebaseAuthController';
import { AccessLogService } from '../../domain/services/AccessLogService';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';

jest.mock('../../infrastructure/config', () => ({
  config: {
    firebase: {
      enabled: true,
    },
    jwtSecret: 'test-jwt-secret',
  },
}));

jest.mock('../../infrastructure/database/models/AuthUserModel', () => ({
  AuthUserModel: {
    findOne: jest.fn(),
    create: jest.fn(),
    findByIdAndDelete: jest.fn(),
  },
}));

jest.mock('../../infrastructure/database/models/StudentModel', () => ({
  StudentModel: {
    findOne: jest.fn(),
    create: jest.fn(),
  },
}));

jest.mock('../../infrastructure/database/models/ProfessorModel', () => ({
  ProfessorModel: {
    findOne: jest.fn(),
    create: jest.fn(),
  },
}));

jest.mock('../../infrastructure/database/models/ProfessorTenantModel', () => ({
  ProfessorTenantModel: {
    findOne: jest.fn(),
  },
}));

jest.mock('../../infrastructure/services/JwtService', () => ({
  JwtService: jest.fn().mockImplementation(() => ({
    signAccess: jest.fn().mockReturnValue('mock-jwt-token' as any as any),
    signRefresh: jest.fn().mockReturnValue('mock-jwt-token' as any as any),
  })),
}));

jest.mock('../../infrastructure/services/Logger', () => ({
  Logger: jest.fn().mockImplementation(() => ({
    info: jest.fn(),
    error: jest.fn(),
    warn: jest.fn(),
  })),
}));

describe('FirebaseAuthController', () => {
  let controller: FirebaseAuthController;
  let mockRequest: Partial<Request>;
  let mockResponse: Partial<Response>;
  let logAccessSpy: jest.SpyInstance;

  beforeEach(() => {
    jest.clearAllMocks();
    logAccessSpy = jest.spyOn(AccessLogService, 'logAccess').mockImplementation(async () => { });

    mockVerifyIdToken.mockClear();
    mockAuth.mockClear();
    mockAuth.mockReturnValue(mockAuthInstance);

    const firebaseMock = require('../../infrastructure/auth/firebase');
    const firebaseAuth = firebaseMock.default.auth as jest.Mock;
    firebaseAuth.mockReturnValue(mockAuthInstance);

    controller = new FirebaseAuthController();

    mockRequest = {
      body: {},
      ip: '127.0.0.1',
      get: jest.fn().mockReturnValue('jest-test'),
    };

    mockResponse = {
      status: jest.fn().mockReturnThis() as any,
      json: jest.fn().mockReturnThis() as any,
    };
  });

  describe('verifyToken', () => {
    describe('Firebase Disabled', () => {
      it('should return 503 when Firebase is disabled', async () => {
        const mockConfig = {
          config: {
            firebase: {
              enabled: false,
            },
            jwtSecret: 'test-jwt-secret',
          },
        };

        jest.doMock('../../infrastructure/config', () => mockConfig);
        jest.resetModules();
        const { FirebaseAuthController: DisabledController } = require('../../application/controllers/FirebaseAuthController');
        const disabledController = new DisabledController();

        await disabledController.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(503);
        expect(mockResponse.json).toHaveBeenCalledWith({ error: 'Firebase auth disabled' });
      });
    });

    describe('Input Validation', () => {
      it('should return 400 when idToken is missing', async () => {
        mockRequest.body = {};
        (mockResponse.status as jest.Mock).mockClear();
        (mockResponse.json as jest.Mock).mockClear();
        mockVerifyIdToken.mockClear();

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(400);
        expect(mockResponse.json).toHaveBeenCalledWith({ error: 'ID token is required' });
        expect(mockVerifyIdToken).not.toHaveBeenCalled();
      });

      it('should return 400 when idToken is empty', async () => {
        mockRequest.body = { idToken: '' };
        (mockResponse.status as jest.Mock).mockClear();
        (mockResponse.json as jest.Mock).mockClear();
        mockVerifyIdToken.mockClear();

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(400);
        expect(mockResponse.json).toHaveBeenCalledWith({ error: 'ID token is required' });
        expect(mockVerifyIdToken).not.toHaveBeenCalled();
      });
    });

    describe('Token Verification', () => {
      beforeEach(() => {
        mockRequest.body = { idToken: 'valid-firebase-token' };
        const firebaseMock = require('../../infrastructure/auth/firebase');
        const firebaseAuth = firebaseMock.default.auth as jest.Mock;
        firebaseAuth.mockReturnValue(mockAuthInstance);
      });

      it('should return 401 when token verification fails', async () => {
        const mockError = new Error('Invalid token');
        mockVerifyIdToken.mockRejectedValue(mockError);
        (mockResponse.status as jest.Mock).mockClear();
        (mockResponse.json as jest.Mock).mockClear();

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(401);
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ error: 'Token inválido o expirado' })
        );
      });

      it('should handle Firebase service errors', async () => {
        const mockError = new Error('Firebase service unavailable');
        mockVerifyIdToken.mockRejectedValue(mockError);
        (mockResponse.status as jest.Mock).mockClear();
        (mockResponse.json as jest.Mock).mockClear();

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(401);
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ error: 'Token inválido o expirado' })
        );
      });
    });

    describe('User Management', () => {
      const mockDecodedToken = {
        uid: 'firebase-uid-123',
        email: 'test@example.com',
        name: 'Test User',
      };

      beforeEach(() => {
        mockRequest.body = { idToken: 'valid-firebase-token' };
        const firebaseMock = require('../../infrastructure/auth/firebase');
        const firebaseAuth = firebaseMock.default.auth as jest.Mock;
        firebaseAuth.mockReturnValue(mockAuthInstance);
        mockVerifyIdToken.mockResolvedValue(mockDecodedToken);
      });

      it('should return JWT token for existing user', async () => {
        const mockUser = {
          _id: 'user-id-123',
          role: 'student',
          firebaseUid: 'firebase-uid-123',
          email: 'test@example.com',
          name: 'Test User',
        };

        (AuthUserModel.findOne as jest.Mock).mockResolvedValue(mockUser);
        (StudentModel.findOne as jest.Mock).mockResolvedValue({
          _id: 'student-id-123',
          authUserId: 'user-id-123',
        });

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.json).toHaveBeenCalled();
        expect(mockResponse.status).not.toHaveBeenCalledWith(500);
        expect(logAccessSpy).toHaveBeenCalled();
        expect(mockResponse.status).not.toHaveBeenCalledWith(500);
        expect(logAccessSpy).toHaveBeenCalled();
      });

      it('should create missing student profile for existing user', async () => {
        const mockUser = {
          _id: 'user-id-123',
          role: 'student',
          firebaseUid: 'firebase-uid-123',
          email: 'test@example.com',
          name: 'Test User',
        };

        const mockStudent = {
          _id: 'student-id-123',
          authUserId: 'user-id-123',
        };

        (AuthUserModel.findOne as jest.Mock).mockResolvedValue(mockUser);
        (StudentModel.findOne as jest.Mock).mockResolvedValue(null);
        (StudentModel.create as jest.Mock).mockResolvedValue(mockStudent);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.json).toHaveBeenCalled();
        expect(mockResponse.status).not.toHaveBeenCalledWith(500);
      });

      it('should create missing professor profile for existing user', async () => {
        const mockUser = {
          _id: 'user-id-456',
          role: 'professor',
          firebaseUid: 'firebase-uid-123',
          email: 'test@example.com',
          name: 'Test User',
        };

        const mockProfessor = {
          _id: 'professor-id-456',
          authUserId: 'user-id-456',
        };

        (AuthUserModel.findOne as jest.Mock).mockResolvedValue(mockUser);
        (ProfessorModel.findOne as jest.Mock).mockResolvedValue(null);
        (ProfessorModel.create as jest.Mock).mockResolvedValue(mockProfessor);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.json).toHaveBeenCalled();
        expect(mockResponse.status).not.toHaveBeenCalledWith(500);
      });

      it('should reject linking by email when email is not verified', async () => {
        const save = jest.fn();
        mockVerifyIdToken.mockResolvedValue({ ...mockDecodedToken, email_verified: false });
        (AuthUserModel.findOne as jest.Mock)
          .mockResolvedValueOnce(null)
          .mockResolvedValueOnce({ _id: 'user-id-789', role: 'student', email: 'test@example.com', save });

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(403);
        expect(save).not.toHaveBeenCalled();
      });

      it.each(['tenant_admin', 'super_admin'])('should reject %s linked by uid when email is not verified', async (role) => {
        mockVerifyIdToken.mockResolvedValue({ ...mockDecodedToken, email_verified: false });
        (AuthUserModel.findOne as jest.Mock).mockResolvedValueOnce({
          _id: 'user-id-789',
          role,
          email: 'test@example.com',
          firebaseUid: 'firebase-uid-123',
        });

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(403);
      });

      it('should allow tenant_admin linked by uid when email is verified', async () => {
        mockVerifyIdToken.mockResolvedValue({ ...mockDecodedToken, email_verified: true });
        (AuthUserModel.findOne as jest.Mock).mockResolvedValueOnce({
          _id: 'user-id-789',
          role: 'tenant_admin',
          email: 'test@example.com',
          firebaseUid: 'firebase-uid-123',
        });

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).not.toHaveBeenCalledWith(403);
      });

      it('should allow existing user linked by uid when email is not verified', async () => {
        mockVerifyIdToken.mockResolvedValue({ ...mockDecodedToken, email_verified: false });
        (AuthUserModel.findOne as jest.Mock).mockResolvedValueOnce({
          _id: 'user-id-789',
          role: 'student',
          email: 'test@example.com',
          name: 'Test User',
          firebaseUid: 'firebase-uid-123',
        });
        (StudentModel.findOne as jest.Mock).mockResolvedValue({ _id: 'student-id-789' });

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).not.toHaveBeenCalledWith(403);
        expect(mockResponse.json).toHaveBeenCalled();
      });

      it('should link Firebase UID to existing user by email', async () => {
        const mockUser = {
          _id: 'user-id-789',
          role: 'student',
          email: 'test@example.com',
          name: 'Test User',
          save: jest.fn().mockResolvedValue(true as any as any),
        };

        mockVerifyIdToken.mockResolvedValue({ ...mockDecodedToken, email_verified: true });
        (AuthUserModel.findOne as jest.Mock)
          .mockResolvedValueOnce(null)
          .mockResolvedValueOnce(mockUser);

        (StudentModel.findOne as jest.Mock).mockResolvedValue({
          _id: 'student-id-789',
          authUserId: 'user-id-789',
        });

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.json).toHaveBeenCalled();
        expect(mockResponse.status).not.toHaveBeenCalledWith(500);
      });

      const mockNewUserLookup = () => {
        mockVerifyIdToken.mockResolvedValue({
          uid: 'firebase-uid-123',
          email: 'test@example.com',
          name: 'Test User',
        } as never);
        (AuthUserModel.findOne as jest.Mock)
          .mockResolvedValueOnce(null as never)
          .mockResolvedValueOnce(null as never);
      };

      it('should create new student when role is student', async () => {
        mockNewUserLookup();
        mockRequest.body = { idToken: 'valid-token', role: 'student' };
        (AuthUserModel.create as jest.Mock).mockResolvedValue({
          _id: 'user-id-new',
          role: 'student',
          email: 'test@example.com',
          name: 'Test User',
        } as never);
        (StudentModel.create as jest.Mock).mockResolvedValue({} as never);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(AuthUserModel.create).toHaveBeenCalledWith(expect.objectContaining({ role: 'student' }));
        expect(StudentModel.create).toHaveBeenCalled();
        expect(ProfessorModel.create).not.toHaveBeenCalled();
        expect(mockResponse.status).not.toHaveBeenCalled();
      });

      it('should create new professor with phone placeholder when role is professor', async () => {
        mockNewUserLookup();
        mockRequest.body = { idToken: 'valid-token', role: 'professor' };
        (AuthUserModel.create as jest.Mock).mockResolvedValue({
          _id: 'user-id-new',
          role: 'professor',
          email: 'test@example.com',
          name: 'Test User',
        } as never);
        (ProfessorModel.create as jest.Mock).mockResolvedValue({} as never);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(AuthUserModel.create).toHaveBeenCalledWith(expect.objectContaining({ role: 'professor' }));
        expect(ProfessorModel.create).toHaveBeenCalledWith(expect.objectContaining({ phone: '-' }));
        expect(StudentModel.create).not.toHaveBeenCalled();
      });

      it('should return 409 ROLE_REQUIRED and create nothing when new user has no role', async () => {
        mockNewUserLookup();
        mockRequest.body = { idToken: 'valid-token' };

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(409);
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ code: 'ROLE_REQUIRED' })
        );
        expect(AuthUserModel.create).not.toHaveBeenCalled();
        expect(StudentModel.create).not.toHaveBeenCalled();
      });

      it('should return 400 when role is an admin role', async () => {
        mockRequest.body = { idToken: 'valid-token', role: 'super_admin' };

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(400);
        expect(mockVerifyIdToken).not.toHaveBeenCalled();
        expect(AuthUserModel.create).not.toHaveBeenCalled();
      });

      it('should ignore role for existing user', async () => {
        mockVerifyIdToken.mockResolvedValue({ uid: 'firebase-uid-123', email: 'test@example.com' } as never);
        (AuthUserModel.findOne as jest.Mock).mockResolvedValueOnce({
          _id: 'user-id-1',
          role: 'student',
          email: 'test@example.com',
          name: 'Test User',
        } as never);
        (StudentModel.findOne as jest.Mock).mockResolvedValue({ _id: 's1' } as never);
        mockRequest.body = { idToken: 'valid-token', role: 'professor' };

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(AuthUserModel.create).not.toHaveBeenCalled();
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ user: expect.objectContaining({ role: 'student' }) })
        );
      });

      it('should delete AuthUser when profile creation fails', async () => {
        mockNewUserLookup();
        mockRequest.body = { idToken: 'valid-token', role: 'professor' };
        (AuthUserModel.create as jest.Mock).mockResolvedValue({ _id: 'user-id-new', role: 'professor' } as never);
        (ProfessorModel.create as jest.Mock).mockRejectedValue(new Error('fail') as never);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(AuthUserModel.findByIdAndDelete).toHaveBeenCalledWith('user-id-new');
        expect(mockResponse.status).toHaveBeenCalledWith(401);
      });
    });

    describe('pendingInvitation', () => {
      const professorUser = {
        _id: 'user-id-1',
        role: 'professor',
        firebaseUid: 'firebase-uid-123',
        email: 'prof@example.com',
        name: 'Prof',
      };

      beforeEach(() => {
        mockRequest.body = { idToken: 'valid-token' };
        mockVerifyIdToken.mockResolvedValue({ uid: 'firebase-uid-123', email: 'prof@example.com' });
        (AuthUserModel.findOne as jest.Mock).mockResolvedValue(professorUser as never);
        (ProfessorModel.findOne as jest.Mock).mockResolvedValue({ _id: 'prof-1' } as never);
      });

      it('should be true for professor without active tenant link', async () => {
        (ProfessorTenantModel.findOne as jest.Mock).mockResolvedValue(null as never);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(ProfessorTenantModel.findOne).toHaveBeenCalledWith({ professorId: 'prof-1', isActive: true });
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ user: expect.objectContaining({ pendingInvitation: true }) })
        );
      });

      it('should be false for professor with active tenant link', async () => {
        (ProfessorTenantModel.findOne as jest.Mock).mockResolvedValue({ _id: 'link-1' } as never);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ user: expect.objectContaining({ pendingInvitation: false }) })
        );
      });

      it('should be false for students', async () => {
        (AuthUserModel.findOne as jest.Mock).mockResolvedValue({ ...professorUser, role: 'student' } as never);
        (StudentModel.findOne as jest.Mock).mockResolvedValue({ _id: 's-1' } as never);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(ProfessorTenantModel.findOne).not.toHaveBeenCalled();
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ user: expect.objectContaining({ pendingInvitation: false }) })
        );
      });
    });

    describe('Error Handling', () => {
      it('should handle database errors gracefully', async () => {
        mockRequest.body = { idToken: 'valid-firebase-token' };
        const firebaseMock = require('../../infrastructure/auth/firebase');
        const firebaseAuth = firebaseMock.default.auth as jest.Mock;
        firebaseAuth.mockReturnValue(mockAuthInstance);
        mockVerifyIdToken.mockResolvedValue({
          uid: 'firebase-uid-123',
          email: 'test@example.com',
          name: 'Test User',
        });
        (mockResponse.status as jest.Mock).mockClear();
        (mockResponse.json as jest.Mock).mockClear();

        const dbError = new Error('Database connection failed');
        (AuthUserModel.findOne as jest.Mock).mockRejectedValue(dbError);

        await controller.verifyToken(mockRequest as Request, mockResponse as Response);

        expect(mockResponse.status).toHaveBeenCalledWith(401);
        expect(mockResponse.json).toHaveBeenCalledWith(
          expect.objectContaining({ error: expect.any(String) })
        );
      });
    });
  });
});
