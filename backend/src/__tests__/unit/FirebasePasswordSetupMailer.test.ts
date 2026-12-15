/**
 * Tests de FirebasePasswordSetupMailer.ensureUser: invalida credenciales previas de usuarios sin verificar.
 */
const mockGetUserByEmail = jest.fn();
const mockUpdateUser = jest.fn();
const mockRevoke = jest.fn();
const mockCreateUser = jest.fn();

jest.mock('../../infrastructure/auth/firebase', () => ({
  __esModule: true,
  default: {
    auth: () => ({
      getUserByEmail: mockGetUserByEmail,
      updateUser: mockUpdateUser,
      revokeRefreshTokens: mockRevoke,
      createUser: mockCreateUser,
    }),
  },
}));

jest.mock('../../infrastructure/config', () => ({
  config: { firebase: { enabled: true } },
}));

import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import { FirebasePasswordSetupMailer } from '../../infrastructure/services/FirebasePasswordSetupMailer';

describe('FirebasePasswordSetupMailer', () => {
  const mailer = new FirebasePasswordSetupMailer();

  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe('ensureUser', () => {
    it('resets password and revokes tokens for existing unverified user', async () => {
      mockGetUserByEmail.mockResolvedValue({ uid: 'u1', emailVerified: false } as never);

      const uid = await mailer.ensureUser('a@b.com', 'A');

      expect(uid).toBe('u1');
      expect(mockUpdateUser).toHaveBeenCalledWith(
        'u1',
        expect.objectContaining({ emailVerified: false, password: expect.stringMatching(/^[0-9a-f]{64}$/) })
      );
      expect(mockRevoke).toHaveBeenCalledWith('u1');
    });

    it('leaves verified existing user untouched', async () => {
      mockGetUserByEmail.mockResolvedValue({ uid: 'u2', emailVerified: true } as never);

      const uid = await mailer.ensureUser('a@b.com', 'A');

      expect(uid).toBe('u2');
      expect(mockUpdateUser).not.toHaveBeenCalled();
      expect(mockRevoke).not.toHaveBeenCalled();
    });

    it('creates user when not found', async () => {
      mockGetUserByEmail.mockRejectedValue({ code: 'auth/user-not-found' } as never);
      mockCreateUser.mockResolvedValue({ uid: 'u3' } as never);

      expect(await mailer.ensureUser('a@b.com', 'A')).toBe('u3');
      expect(mockUpdateUser).not.toHaveBeenCalled();
    });
  });
});
