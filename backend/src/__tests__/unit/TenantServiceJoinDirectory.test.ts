import { describe, it, beforeEach, afterEach, expect, jest } from '@jest/globals';
import { TenantService } from '../../application/services/TenantService';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { TenantMembershipLimitError } from '../../application/services/TenantMembershipLimitError';

describe('TenantService - joinStudentToDirectoryTenant', () => {
  let service: TenantService;
  let findOne: jest.SpiedFunction<typeof TenantModel.findOne>;
  let isMember: jest.SpiedFunction<TenantService['isStudentMember']>;
  let addStudent: jest.SpiedFunction<TenantService['addStudentToTenant']>;

  const mockTenant = (tenant: unknown): void => {
    findOne.mockReturnValue({ select: jest.fn().mockResolvedValue(tenant as never) } as never);
  };

  beforeEach(() => {
    service = new TenantService();
    findOne = jest.spyOn(TenantModel, 'findOne');
    isMember = jest.spyOn(service, 'isStudentMember');
    addStudent = jest.spyOn(service, 'addStudentToTenant').mockResolvedValue({} as never);
    jest.spyOn(StudentTenantModel, 'countDocuments').mockResolvedValue(0 as never);
  });

  afterEach(() => {
    jest.restoreAllMocks();
  });

  it('une al alumno por primera vez', async () => {
    mockTenant({ _id: { toString: () => 't1' }, name: 'Club' });
    isMember.mockResolvedValue(false);
    expect(await service.joinStudentToDirectoryTenant('s1', 't1')).toEqual({ id: 't1', name: 'Club', created: true });
    expect(addStudent).toHaveBeenCalledWith('s1', 't1');
  });

  it('es idempotente si ya es miembro', async () => {
    mockTenant({ _id: { toString: () => 't1' }, name: 'Club' });
    isMember.mockResolvedValue(true);
    expect((await service.joinStudentToDirectoryTenant('s1', 't1'))?.created).toBe(false);
  });

  it('filtra por club activo y visible en el directorio', async () => {
    mockTenant(null);
    await service.joinStudentToDirectoryTenant('s1', 't1');
    expect(findOne).toHaveBeenCalledWith({ _id: 't1', isActive: true, listedInDirectory: { $ne: false } });
  });

  it('devuelve null y no une si el club no existe, está inactivo u oculto', async () => {
    mockTenant(null);
    expect(await service.joinStudentToDirectoryTenant('s1', 't1')).toBeNull();
    expect(addStudent).not.toHaveBeenCalled();
  });

  it('solo une al club indicado', async () => {
    mockTenant({ _id: { toString: () => 't1' }, name: 'Club' });
    isMember.mockResolvedValue(false);
    await service.joinStudentToDirectoryTenant('s1', 't1');
    expect(addStudent).toHaveBeenCalledTimes(1);
  });

  describe('tope de clubes activos', () => {
    let count: jest.SpiedFunction<typeof StudentTenantModel.countDocuments>;

    beforeEach(() => {
      count = StudentTenantModel.countDocuments as unknown as typeof count;
      mockTenant({ _id: { toString: () => 'b'.repeat(24) }, name: 'Club' });
    });

    it('permite unirse con 19 clubes activos', async () => {
      isMember.mockResolvedValue(false);
      count.mockResolvedValue(19 as never);
      expect((await service.joinStudentToDirectoryTenant('a'.repeat(24), 'b'.repeat(24)))?.created).toBe(true);
      expect(addStudent).toHaveBeenCalled();
    });

    it('rechaza con 20 clubes activos', async () => {
      isMember.mockResolvedValue(false);
      count.mockResolvedValue(20 as never);
      await expect(service.joinStudentToDirectoryTenant('a'.repeat(24), 'b'.repeat(24))).rejects.toBeInstanceOf(TenantMembershipLimitError);
      expect(addStudent).not.toHaveBeenCalled();
    });

    it('sigue idempotente si ya es miembro con 20 clubes', async () => {
      isMember.mockResolvedValue(true);
      count.mockResolvedValue(20 as never);
      expect((await service.joinStudentToDirectoryTenant('a'.repeat(24), 'b'.repeat(24)))?.created).toBe(false);
    });
  });
});
