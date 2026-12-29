import { describe, it, beforeAll, afterAll, beforeEach, expect, jest } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { Request, Response } from 'express';
import { StudentDashboardController } from '../../application/controllers/StudentDashboardController';
import { ProfessorDashboardController } from '../../application/controllers/ProfessorDashboardController';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { UserPreferencesModel } from '../../infrastructure/database/models/UserPreferencesModel';

const createResponse = () => {
  const res = {
    status: jest.fn(),
    json: jest.fn(),
  };
  res.status.mockReturnValue(res);
  res.json.mockReturnValue(res);
  return res;
};

describe('active-tenant en club suspendido', () => {
  let mongo: MongoMemoryServer;
  const studentController = new StudentDashboardController();
  const professorController = new ProfessorDashboardController();
  let tenantId: Types.ObjectId;

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  beforeEach(async () => {
    await Promise.all([
      AuthUserModel.deleteMany({}),
      StudentModel.deleteMany({}),
      ProfessorModel.deleteMany({}),
      StudentTenantModel.deleteMany({}),
      ProfessorTenantModel.deleteMany({}),
      TenantModel.deleteMany({}),
      UserPreferencesModel.deleteMany({}),
    ]);

    const admin = await AuthUserModel.create({
      email: 'admin@test.com',
      name: 'Admin',
      role: 'tenant_admin',
    });
    const tenant = await TenantModel.create({
      name: 'Club suspendido',
      slug: 'club-suspendido',
      adminUserId: admin._id,
      isActive: false,
    });
    tenantId = tenant._id;
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  const createStudent = async (uid: string, member: boolean) => {
    const auth = await AuthUserModel.create({
      email: `${uid}@test.com`,
      name: uid,
      role: 'student',
      firebaseUid: uid,
    });
    const student = await StudentModel.create({
      authUserId: auth._id,
      name: uid,
      email: `${uid}@test.com`,
      membershipType: 'basic',
    });
    if (member) {
      await StudentTenantModel.create({ studentId: student._id, tenantId });
    }
    return { auth, student };
  };

  const createProfessor = async (uid: string, member: boolean) => {
    const auth = await AuthUserModel.create({
      email: `${uid}@test.com`,
      name: uid,
      role: 'professor',
      firebaseUid: uid,
    });
    const professor = await ProfessorModel.create({
      authUserId: auth._id,
      name: uid,
      email: `${uid}@test.com`,
      phone: '1',
      hourlyRate: 1,
      experienceYears: 1,
    });
    if (member) {
      await ProfessorTenantModel.create({ professorId: professor._id, tenantId, isActive: true });
    }
    return { auth, professor };
  };

  it('permite al alumno miembro fijar un club suspendido como activo', async () => {
    const { auth } = await createStudent('student-member', true);
    const req = {
      user: { uid: auth.firebaseUid },
      body: { tenantId: tenantId.toString() },
    } as unknown as Request;
    const res = createResponse();

    await studentController.setActiveTenant(req, res as unknown as Response);

    expect(res.status).not.toHaveBeenCalled();
    expect(res.json).toHaveBeenCalledWith({
      message: 'Centro configurado',
      tenantId: tenantId.toString(),
      tenantName: 'Club suspendido',
    });
    const preferences = await UserPreferencesModel.findOne({ userId: auth._id });
    expect(preferences?.favoriteTenants.map((id) => id.toString())).toEqual([tenantId.toString()]);
  });

  it('rechaza al alumno que no pertenece al club suspendido', async () => {
    const { auth } = await createStudent('student-outsider', false);
    const req = {
      user: { uid: auth.firebaseUid },
      body: { tenantId: tenantId.toString() },
    } as unknown as Request;
    const res = createResponse();

    await studentController.setActiveTenant(req, res as unknown as Response);

    expect(res.status).toHaveBeenCalledWith(403);
    expect(res.json).toHaveBeenCalledWith({
      success: false,
      message: 'No perteneces a este club',
    });
    expect(await UserPreferencesModel.findOne({ userId: auth._id })).toBeNull();
  });

  it('permite al profesor miembro fijar un club suspendido como activo', async () => {
    const { auth } = await createProfessor('professor-member', true);
    const req = {
      user: { uid: auth.firebaseUid },
      body: { tenantId: tenantId.toString() },
    } as unknown as Request;
    const res = createResponse();

    await professorController.setActiveTenant(req, res as unknown as Response);

    expect(res.status).not.toHaveBeenCalled();
    expect(res.json).toHaveBeenCalledWith({
      message: 'Centro configurado',
      tenantId: tenantId.toString(),
      tenantName: 'Club suspendido',
    });
    const preferences = await UserPreferencesModel.findOne({ userId: auth._id });
    expect(preferences?.favoriteTenants.map((id) => id.toString())).toEqual([tenantId.toString()]);
  });

  it('rechaza al profesor que no pertenece al club suspendido', async () => {
    const { auth } = await createProfessor('professor-outsider', false);
    const req = {
      user: { uid: auth.firebaseUid },
      body: { tenantId: tenantId.toString() },
    } as unknown as Request;
    const res = createResponse();

    await professorController.setActiveTenant(req, res as unknown as Response);

    expect(res.status).toHaveBeenCalledWith(403);
    expect(res.json).toHaveBeenCalledWith({
      error: 'El profesor no tiene acceso a este centro',
    });
    expect(await UserPreferencesModel.findOne({ userId: auth._id })).toBeNull();
  });

  it('devuelve el club suspendido como favorito activo del alumno con isActive=false', async () => {
    const { auth } = await createStudent('student-get', true);
    await UserPreferencesModel.create({
      userId: auth._id,
      favoriteProfessors: [],
      favoriteTenants: [tenantId],
    });
    const req = { user: { uid: auth.firebaseUid } } as unknown as Request;
    const res = createResponse();

    await studentController.getActiveTenant(req, res as unknown as Response);

    expect(res.status).not.toHaveBeenCalled();
    expect(res.json).toHaveBeenCalledWith(
      expect.objectContaining({
        tenantId: tenantId.toString(),
        tenantName: 'Club suspendido',
        isActive: false,
      }),
    );
  });

  it('devuelve el club suspendido como favorito activo del profesor con isActive=false', async () => {
    const { auth } = await createProfessor('professor-get', true);
    await UserPreferencesModel.create({
      userId: auth._id,
      favoriteProfessors: [],
      favoriteTenants: [tenantId],
    });
    const req = { user: { uid: auth.firebaseUid } } as unknown as Request;
    const res = createResponse();

    await professorController.getActiveTenant(req, res as unknown as Response);

    expect(res.status).not.toHaveBeenCalled();
    expect(res.json).toHaveBeenCalledWith(
      expect.objectContaining({
        tenantId: tenantId.toString(),
        tenantName: 'Club suspendido',
        isActive: false,
      }),
    );
  });
});
