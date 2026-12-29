/**
 * Unit Tests for TenantAdminController
 * TEN-88: MT-BACK-006 - Testing de TenantAdminController
 */

import { describe, it, beforeEach, expect, jest, beforeAll, afterAll } from '@jest/globals';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { TenantService } from '../../application/services/TenantService';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { ProfessorModel } from '../../infrastructure/database/models/ProfessorModel';
import { ProfessorTenantModel } from '../../infrastructure/database/models/ProfessorTenantModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { TransactionModel } from '../../infrastructure/database/models/TransactionModel';
import { StudentTenantModel } from '../../infrastructure/database/models/StudentTenantModel';
import { BalanceMovementModel } from '../../infrastructure/database/models/BalanceMovementModel';
import { StudentModel } from '../../infrastructure/database/models/StudentModel';
import { ScheduleModel } from '../../infrastructure/database/models/ScheduleModel';
import { Request, Response } from 'express';
import { EmailService } from '../../infrastructure/services/EmailService';

// Mock EmailService
const mockSendInvitationEmail = jest.fn().mockResolvedValue(true);
jest.mock('../../infrastructure/services/EmailService', () => {
  return {
    EmailService: jest.fn().mockImplementation(() => {
      return {
        sendInvitationEmail: mockSendInvitationEmail,
      };
    }),
  };
});

describe('TenantAdminController', () => {
  let mongo: MongoMemoryServer;
  let controller: TenantAdminController;
  let tenantService: TenantService;
  let tenantId: string;
  let tenantAdminId: string;
  let mockRequest: any;
  let mockResponse: any;

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    const mongoUri = mongo.getUri();
    await mongoose.connect(mongoUri);
    tenantService = new TenantService();
    controller = new TenantAdminController(tenantService);
  });

  beforeEach(async () => {
    // Clean up
    await TenantModel.deleteMany({});
    await TenantAdminModel.deleteMany({});
    await AuthUserModel.deleteMany({});
    await ProfessorModel.deleteMany({});
    await ProfessorTenantModel.deleteMany({});
    await CourtModel.deleteMany({});
    await BookingModel.deleteMany({});
    await PaymentModel.deleteMany({});
    await TransactionModel.deleteMany({});
    await StudentTenantModel.deleteMany({});
    await StudentModel.deleteMany({});
    await ScheduleModel.deleteMany({});

    // Create Tenant Admin
    const adminUser = await AuthUserModel.create({
      email: 'admin@test.com',
      name: 'Tenant Admin',
      role: 'tenant_admin',
    });
    tenantAdminId = adminUser._id.toString();

    // Create Tenant
    const tenant = await TenantModel.create({
      name: 'Test Center',
      slug: 'test-center',
      adminUserId: adminUser._id,
      isActive: true,
    });
    tenantId = tenant._id.toString();

    // Create TenantAdmin relation
    await TenantAdminModel.create({
      tenantId: tenant._id,
      adminUserId: adminUser._id,
      isActive: true,
    });

    // Setup mocks
    mockRequest = {
      user: { id: tenantAdminId, role: 'tenant_admin' },
      tenantId,
      params: {},
      query: {},
      body: {},
    };

    mockResponse = {
      status: jest.fn().mockReturnThis(),
      json: jest.fn().mockReturnThis(),
    };

    mockSendInvitationEmail.mockClear();
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  describe('getTenantInfo', () => {
    it('should return tenant information', async () => {
      await controller.getTenantInfo(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          id: tenantId,
          name: 'Test Center',
          slug: 'test-center',
        }),
      );
    });

    it('should return 401 if user is not authenticated', async () => {
      mockRequest.user = undefined;

      await controller.getTenantInfo(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(401);
    });

    it('should return 404 if user is not admin of any tenant', async () => {
      await TenantAdminModel.deleteMany({});
      mockRequest.user = { id: tenantAdminId, role: 'tenant_admin' };

      await controller.getTenantInfo(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
    });
  });

  describe('getOnboardingStatus', () => {
    it('should return onboarding status for tenant admin', async () => {
      await controller.getOnboardingStatus(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          steps: expect.objectContaining({
            profile: expect.any(Boolean),
            hours: expect.any(Boolean),
            courts: expect.any(Boolean),
            pricing: expect.any(Boolean),
            professors: expect.any(Boolean),
          }),
          isComplete: expect.any(Boolean),
        }),
      );
    });

    it('should return 401 if user is not authenticated', async () => {
      mockRequest.user = undefined;

      await controller.getOnboardingStatus(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(401);
    });

    it('should return 404 if user is not admin of any tenant', async () => {
      await TenantAdminModel.deleteMany({});
      mockRequest.user = { id: tenantAdminId, role: 'tenant_admin' };

      await controller.getOnboardingStatus(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
    });

    it('should calculate onboarding status from real data', async () => {
      // Tenant has name but no logo, no hours, no courts, no pricing, no professors
      await controller.getOnboardingStatus(mockRequest as Request, mockResponse as Response);

      const response = mockResponse.json.mock.calls[0][0];
      expect(response.steps.profile).toBe(false); // no logo
      expect(response.steps.hours).toBe(false); // no hours
      expect(response.steps.courts).toBe(false); // no courts
      expect(response.steps.pricing).toBe(false); // no pricing
      expect(response.steps.professors).toBe(false); // no professors
      expect(response.isComplete).toBe(false);
    });

    it('should mark onboarding as complete when all steps are done', async () => {
      // Update tenant with all required data
      await TenantModel.findByIdAndUpdate(tenantId, {
        config: {
          logo: 'logo.png',
          operatingHours: {
            schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
          },
          basePricing: {
            individualClass: 50000,
          },
        },
      });

      // Create a court
      await CourtModel.create({
        tenantId: new Types.ObjectId(tenantId),
        name: 'Cancha 1',
        price: 50000,
        isActive: true,
      });

      // Create a professor
      const professor = await ProfessorModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Profesor Test',
        email: 'prof@test.com',
        phone: '1234567890',
        hourlyRate: 50000,
        isActive: true,
      });
      await ProfessorTenantModel.create({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      });

      await controller.getOnboardingStatus(mockRequest as Request, mockResponse as Response);

      const response = mockResponse.json.mock.calls[0][0];
      expect(response.steps.profile).toBe(true);
      expect(response.steps.hours).toBe(true);
      expect(response.steps.courts).toBe(true);
      expect(response.steps.pricing).toBe(true);
      expect(response.steps.professors).toBe(true);
      expect(response.isComplete).toBe(true);
      expect(response.completedAt).toBeDefined();
    });
  });

  describe('listPayments', () => {
    it('should list payments with date range and gateway filters', async () => {
      const tenantObjectId = new Types.ObjectId(tenantId);
      const studentObjectId = new Types.ObjectId();
      await StudentModel.create({
        _id: studentObjectId,
        authUserId: new Types.ObjectId(),
        name: 'Cliente Pago',
        email: 'pago@test.com',
        membershipType: 'basic',
      });

      await TransactionModel.create([
        {
          tenantId: tenantObjectId,
          studentId: studentObjectId,
          reference: 'TRX-1',
          amount: 50000,
          currency: 'COP',
          status: 'APPROVED',
          gateway: 'WOMPI',
          customerEmail: 'cliente2@gmail.com',
          paymentMethodType: 'CARD',
          createdAt: new Date('2026-01-10T10:00:00Z'),
          metadata: { bookingInfo: { price: 50000 } },
        },
        {
          tenantId: tenantObjectId,
          studentId: studentObjectId,
          reference: 'TRX-2',
          amount: 60000,
          currency: 'COP',
          status: 'PENDING',
          gateway: 'STRIPE',
          createdAt: new Date('2026-01-10T10:00:00Z'),
        },
      ]);

      mockRequest.query = {
        from: '2026-01-01',
        to: '2026-01-31',
        gateway: 'WOMPI',
        channel: 'direct',
        paymentMethodType: 'CARD',
        page: '1',
        limit: '10',
      };

      await controller.listPayments(
        mockRequest as Request,
        mockResponse as Response,
      );

      const responsePayload = mockResponse.json.mock.calls[0][0];
      expect(responsePayload.pagination.total).toBe(1);
      expect(responsePayload.payments).toHaveLength(1);
      expect(responsePayload.payments[0].reference).toBe('TRX-1');
      expect(responsePayload.payments[0].gateway).toBe('WOMPI');
      expect(responsePayload.payments[0].studentName).toBe('Cliente Pago');
      expect(responsePayload.payments[0].customerEmail).toBe(
        'cliente2@gmail.com',
      );
      expect(responsePayload.payments[0].paymentMethodType).toBe('CARD');
      expect(responsePayload.payments[0].channel).toBe('direct');
    });
  });

  describe('updateTenantConfig', () => {
    it('should update tenant configuration', async () => {
      mockRequest.body = {
        name: 'Updated Center',
        config: {
          logo: 'https://example.com/logo.png',
          website: 'https://example.com',
          address: '123 Main St',
        },
      };

      await controller.updateTenantConfig(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          name: 'Updated Center',
          config: expect.objectContaining({
            logo: 'https://example.com/logo.png',
            website: 'https://example.com',
            address: '123 Main St',
          }),
        }),
      );
    });

    it('should return 401 if user is not authenticated', async () => {
      mockRequest.user = undefined;
      mockRequest.body = { name: 'Updated Center' };

      await controller.updateTenantConfig(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(401);
    });
  });

  describe('listProfessors', () => {
    it('should return list of professors', async () => {
      // Create professor
      const profAuth = await AuthUserModel.create({
        email: 'prof@test.com',
        name: 'Professor',
        role: 'professor',
      });

      const professor = await ProfessorModel.create({
        authUserId: profAuth._id,
        name: 'Professor',
        email: 'prof@test.com',
        phone: '123456789',
        hourlyRate: 100,
        experienceYears: 5,
      });

      await ProfessorTenantModel.create({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      });

      await controller.listProfessors(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          professors: expect.arrayContaining([
            expect.objectContaining({
              name: 'Professor',
              email: 'prof@test.com',
            }),
          ]),
        }),
      );
    });

    it('should return 400 if tenantId is missing', async () => {
      mockRequest.tenantId = undefined;

      await controller.listProfessors(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
    });
  });

  describe('inviteProfessor', () => {
    it('should add existing professor to tenant', async () => {
      // Create professor
      const profAuth = await AuthUserModel.create({
        email: 'prof@test.com',
        name: 'Professor',
        role: 'professor',
      });

      const professor = await ProfessorModel.create({
        authUserId: profAuth._id,
        name: 'Professor',
        email: 'prof@test.com',
        phone: '123456789',
        hourlyRate: 100,
        experienceYears: 5,
      });

      mockRequest.body = {
        email: 'prof@test.com',
        pricing: {
          individualClass: 120,
        },
      };

      await controller.inviteProfessor(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(201);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          professorId: professor._id.toString(),
          tenantId,
        }),
      );

      expect(mockSendInvitationEmail).toHaveBeenCalledWith('prof@test.com', 'Test Center');
    });

    it('should return 400 if email is missing', async () => {
      mockRequest.body = {};

      await controller.inviteProfessor(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
    });

    it('should create professor automatically if does not exist', async () => {
      mockRequest.body = { email: 'nonexistent@test.com' };

      await controller.inviteProfessor(mockRequest as Request, mockResponse as Response);

      // Should create the professor automatically and return 201
      expect(mockResponse.status).toHaveBeenCalledWith(201);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          tenantId,
          message: 'Profesor agregado al tenant exitosamente',
        }),
      );

      expect(mockSendInvitationEmail).toHaveBeenCalledWith('nonexistent@test.com', 'Test Center');
    });
  });

  describe('activateProfessor', () => {
    it('should activate professor in tenant', async () => {
      // Create professor
      const profAuth = await AuthUserModel.create({
        email: 'prof@test.com',
        name: 'Professor',
        role: 'professor',
      });

      const professor = await ProfessorModel.create({
        authUserId: profAuth._id,
        name: 'Professor',
        email: 'prof@test.com',
        phone: '123456789',
        hourlyRate: 100,
        experienceYears: 5,
      });

      const professorTenant = await ProfessorTenantModel.create({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
        isActive: false,
      });

      mockRequest.params = { id: professor._id.toString() };

      await controller.activateProfessor(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          isActive: true,
        }),
      );
    });

    it('should return 404 if professor does not exist', async () => {
      mockRequest.params = { id: new Types.ObjectId().toString() };

      await controller.activateProfessor(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
    });
  });

  describe('deactivateProfessor', () => {
    it('should deactivate professor in tenant', async () => {
      // Create professor
      const profAuth = await AuthUserModel.create({
        email: 'prof@test.com',
        name: 'Professor',
        role: 'professor',
      });

      const professor = await ProfessorModel.create({
        authUserId: profAuth._id,
        name: 'Professor',
        email: 'prof@test.com',
        phone: '123456789',
        hourlyRate: 100,
        experienceYears: 5,
      });

      await ProfessorTenantModel.create({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      });

      mockRequest.params = { id: professor._id.toString() };

      await controller.deactivateProfessor(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          isActive: false,
        }),
      );
    });
  });

  describe('listCourts', () => {
    it('should return list of courts', async () => {
      await CourtModel.create({
        tenantId: new Types.ObjectId(tenantId),
        name: 'Cancha 1',
        type: 'tennis',
        price: 50,
        isActive: true,
      });

      await controller.listCourts(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          courts: expect.arrayContaining([
            expect.objectContaining({
              name: 'Cancha 1',
              type: 'tennis',
              price: 50,
            }),
          ]),
        }),
      );
    });
  });

  describe('createCourt', () => {
    it('should create a court', async () => {
      mockRequest.body = {
        name: 'Cancha 1',
        type: 'tennis',
        price: 50,
        description: 'Cancha central',
      };

      await controller.createCourt(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(201);
      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          name: 'Cancha 1',
          type: 'tennis',
          price: 50,
        }),
      );
    });

    it('should return 400 if required fields are missing', async () => {
      mockRequest.body = {
        name: 'Cancha 1',
        // Missing type and price
      };

      await controller.createCourt(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
    });
  });

  describe('updateCourt', () => {
    it('should update a court', async () => {
      const court = await CourtModel.create({
        tenantId: new Types.ObjectId(tenantId),
        name: 'Cancha 1',
        type: 'tennis',
        price: 50,
        isActive: true,
      });

      mockRequest.params = { id: court._id.toString() };
      mockRequest.body = {
        name: 'Cancha Central',
        price: 60,
      };

      await controller.updateCourt(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          name: 'Cancha Central',
          price: 60,
        }),
      );
    });

    it('should return 404 if court does not exist', async () => {
      mockRequest.params = { id: new Types.ObjectId().toString() };
      mockRequest.body = { name: 'Updated Court' };

      await controller.updateCourt(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
    });
  });

  describe('getMetrics', () => {
    it('should return tenant metrics', async () => {
      // Create test data
      const profAuth = await AuthUserModel.create({
        email: 'prof@test.com',
        name: 'Professor',
        role: 'professor',
      });

      const professor = await ProfessorModel.create({
        authUserId: profAuth._id,
        name: 'Professor',
        email: 'prof@test.com',
        phone: '123456789',
        hourlyRate: 100,
        experienceYears: 5,
      });

      await ProfessorTenantModel.create({
        professorId: professor._id,
        tenantId: new Types.ObjectId(tenantId),
        isActive: true,
      });

      await CourtModel.create({
        tenantId: new Types.ObjectId(tenantId),
        name: 'Cancha 1',
        type: 'tennis',
        price: 50,
        isActive: true,
      });

      await PaymentModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(),
        professorId: professor._id,
        amount: 100,
        date: new Date(),
        method: 'cash',
        concept: 'Payment',
      });

      await controller.getMetrics(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          bookings: expect.objectContaining({
            total: expect.any(Number),
          }),
          payments: expect.objectContaining({
            total: expect.any(Number),
            revenue: expect.any(Number),
          }),
          users: expect.objectContaining({
            professors: 1,
            students: expect.any(Number),
          }),
          courts: expect.objectContaining({
            total: 1,
          }),
        }),
      );
    });

    it('should return 400 if tenantId is missing', async () => {
      mockRequest.tenantId = undefined;

      await controller.getMetrics(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
    });
  });

  describe('listBookings', () => {
    it('should return list of bookings for the tenant', async () => {
      // Create a student
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      // Create a booking
      await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
        bookingDate: new Date(),
      });

      await controller.listBookings(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          bookings: expect.arrayContaining([
            expect.objectContaining({
              price: 50,
              status: 'confirmed',
            }),
          ]),
          pagination: expect.any(Object),
        }),
      );
    });

    it('should return startTime and endTime for court_rental bookings without schedule', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      const bookingDate = new Date('2026-01-26T10:00:00Z');
      const endTime = new Date('2026-01-26T11:00:00Z');

      await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
        bookingDate: bookingDate,
        endTime: endTime,
      });

      await controller.listBookings(mockRequest as Request, mockResponse as Response);

      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;
      const booking = responseData.bookings[0];

      expect(booking.startTime).toBeDefined();
      expect(booking.endTime).toBeDefined();
      expect(new Date(booking.startTime).getTime()).toBe(bookingDate.getTime());
      expect(new Date(booking.endTime).getTime()).toBe(endTime.getTime());
    });

    it('should return startTime and endTime from schedule for bookings with schedule', async () => {
      const ScheduleModel = require('../../infrastructure/database/models/ScheduleModel').ScheduleModel;
      const ProfessorModel = require('../../infrastructure/database/models/ProfessorModel').ProfessorModel;

      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      const professor = await ProfessorModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Professor',
        email: 'professor@test.com',
        phone: '123456789',
        hourlyRate: 100,
        experienceYears: 5,
      });

      const scheduleStartTime = new Date('2026-01-26T14:00:00Z');
      const scheduleEndTime = new Date('2026-01-26T15:00:00Z');

      const schedule = await ScheduleModel.create({
        tenantId: new Types.ObjectId(tenantId),
        professorId: professor._id,
        studentId: student._id,
        date: scheduleStartTime,
        startTime: scheduleStartTime,
        endTime: scheduleEndTime,
        isAvailable: false,
        status: 'confirmed',
      });

      await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        professorId: professor._id,
        scheduleId: schedule._id,
        serviceType: 'individual_class',
        price: 100,
        status: 'confirmed',
        bookingDate: new Date('2026-01-26T10:00:00Z'),
        endTime: new Date('2026-01-26T11:00:00Z'),
      });

      await controller.listBookings(mockRequest as Request, mockResponse as Response);

      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;
      const booking = responseData.bookings[0];

      expect(booking.startTime).toBeDefined();
      expect(booking.endTime).toBeDefined();
      expect(new Date(booking.startTime).getTime()).toBe(scheduleStartTime.getTime());
      expect(new Date(booking.endTime).getTime()).toBe(scheduleEndTime.getTime());
    });

    it('should filter bookings by student name search', async () => {
      const student1 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Target Student',
        email: 'target@test.com',
        membershipType: 'basic',
      });

      const student2 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Other Student',
        email: 'other@test.com',
        membershipType: 'basic',
      });

      await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student1._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
      });

      await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student2._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
      });

      mockRequest.query = { search: 'Target' };

      await controller.listBookings(mockRequest as Request, mockResponse as Response);

      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;
      expect(responseData.bookings.length).toBe(1);
      expect(responseData.bookings[0].student.name).toBe('Target Student');
    });
  });

  describe('getBookingDetails', () => {
    it('should return booking details', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      const booking = await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
      });

      mockRequest.params = { id: booking._id.toString() };

      await controller.getBookingDetails(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          id: booking._id.toString(),
          student: expect.objectContaining({
            name: 'Test Student',
          }),
        }),
      );
    });

    it('should return startTime and endTime for court_rental bookings without schedule', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      const bookingDate = new Date('2026-01-26T10:00:00Z');
      const endTime = new Date('2026-01-26T11:00:00Z');

      const booking = await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
        bookingDate: bookingDate,
        endTime: endTime,
      });

      mockRequest.params = { id: booking._id.toString() };

      await controller.getBookingDetails(mockRequest as Request, mockResponse as Response);

      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;

      expect(responseData.startTime).toBeDefined();
      expect(responseData.endTime).toBeDefined();
      expect(new Date(responseData.startTime).getTime()).toBe(bookingDate.getTime());
      expect(new Date(responseData.endTime).getTime()).toBe(endTime.getTime());
    });

    it('should return 404 if booking does not exist', async () => {
      mockRequest.params = { id: new Types.ObjectId().toString() };

      await controller.getBookingDetails(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
    });
  });

  describe('cancelBooking', () => {
    it('should cancel a booking and free up schedule', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      const schedule = await ScheduleModel.create({
        tenantId: new Types.ObjectId(tenantId),
        professorId: new Types.ObjectId(),
        studentId: student._id,
        date: new Date(),
        startTime: new Date(),
        endTime: new Date(),
        isAvailable: false,
      });

      const booking = await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        professorId: new Types.ObjectId(),
        scheduleId: schedule._id,
        serviceType: 'individual_class',
        price: 100,
        status: 'confirmed',
      });

      mockRequest.params = { id: booking._id.toString() };
      mockRequest.body = { reason: 'Test cancellation' };

      await controller.cancelBooking(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          data: expect.objectContaining({ bookingId: booking.id, status: 'cancelled', refundedAmount: 0 }),
        }),
      );

      const updatedBooking = await BookingModel.findById(booking._id);
      expect(updatedBooking?.status).toBe('cancelled');
      expect(updatedBooking?.cancelledBy).toBe('admin');
      expect(updatedBooking?.cancellationReason).toBe('Test cancellation');

      const updatedSchedule = await ScheduleModel.findById(schedule._id);
      expect(updatedSchedule?.isAvailable).toBe(true);
    });
  });

  describe('rescheduleBooking', () => {
    it('responde 409 cuando el servicio lanza BookingConflictError', async () => {
      const { BookingService } = require('../../application/services/BookingService');
      const { BookingConflictError } = require('../../domain/errors/BookingErrors');
      const spy = jest.spyOn(BookingService.prototype, 'rescheduleBooking').mockRejectedValue(new BookingConflictError());
      mockRequest.params = { id: new Types.ObjectId().toString() };
      mockRequest.body = { startTime: '2031-01-10T10:00:00.000Z', endTime: '2031-01-10T11:00:00.000Z' };

      await controller.rescheduleBooking(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(409);
      expect(mockResponse.json).toHaveBeenCalledWith(expect.objectContaining({ success: false }));
      spy.mockRestore();
    });
  });

  describe('getBookingStats', () => {
    it('should return booking statistics', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      const tenantObjectId = new Types.ObjectId(tenantId);

      await BookingModel.create([
        {
          tenantId: tenantObjectId,
          studentId: student._id,
          serviceType: 'court_rental',
          price: 50,
          status: 'completed',
          bookingDate: new Date('2026-01-05T10:00:00Z'),
        },
        {
          tenantId: tenantObjectId,
          studentId: student._id,
          professorId: new Types.ObjectId(),
          scheduleId: new Types.ObjectId(),
          serviceType: 'individual_class',
          price: 100,
          status: 'confirmed',
          bookingDate: new Date('2026-01-06T10:00:00Z'),
        },
      ]);

      await TransactionModel.create([
        {
          tenantId: tenantObjectId,
          studentId: student._id,
          reference: 'TRX-DIRECT',
          amount: 100000,
          currency: 'COP',
          status: 'APPROVED',
          gateway: 'WOMPI',
          metadata: { bookingInfo: { price: 100000 } },
        },
        {
          tenantId: tenantObjectId,
          studentId: student._id,
          reference: 'TRX-WALLET',
          amount: 40000,
          currency: 'COP',
          status: 'APPROVED',
          gateway: 'WOMPI',
        },
      ]);

      await controller.getBookingStats(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          total: 2,
          totalRevenue: 150,
          byStatus: expect.objectContaining({
            completed: expect.objectContaining({ count: 1 }),
            confirmed: expect.objectContaining({ count: 1 }),
          }),
          directRevenue: 100000,
          walletRevenue: 40000,
          revenueTrend: expect.arrayContaining([
            expect.objectContaining({ revenue: 50 }),
            expect.objectContaining({ revenue: 100 }),
          ]),
        }),
      );
    });
  });

  describe('listStudents', () => {
    it('should return list of students for the tenant', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      await StudentTenantModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        balance: 100,
      });

      await controller.listStudents(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          students: expect.arrayContaining([
            expect.objectContaining({
              name: 'Test Student',
              balance: 100,
            }),
          ]),
        }),
      );
    });

    it('should filter students by search', async () => {
      const student1 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Target Student',
        email: 'target@test.com',
        membershipType: 'basic',
      });

      const student2 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Other Student',
        email: 'other@test.com',
        membershipType: 'basic',
      });

      await StudentTenantModel.create([
        { tenantId: new Types.ObjectId(tenantId), studentId: student1._id },
        { tenantId: new Types.ObjectId(tenantId), studentId: student2._id },
      ]);

      mockRequest.query = { search: 'Target' };

      await controller.listStudents(mockRequest as Request, mockResponse as Response);

      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;
      expect(responseData.students.length).toBe(1);
      expect(responseData.students[0].name).toBe('Target Student');
    });

    it('should handle orphan records (missing studentId)', async () => {
      await StudentTenantModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(), // Non-existent student
        balance: 100,
      });

      mockRequest.query = {};

      await controller.listStudents(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          students: expect.not.arrayContaining([
            expect.objectContaining({ id: expect.any(Types.ObjectId) }),
          ]),
        }),
      );
    });
  });

  describe('getStudentDetails', () => {
    it('should return student details and recent bookings', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'premium',
      });

      await StudentTenantModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        balance: 200,
      });

      await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        serviceType: 'court_rental',
        price: 50,
        status: 'confirmed',
      });

      // Add payment to justify balance: 200 (Expected) + 50 (Booking) = 250 (Payment)
      await PaymentModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        amount: 250,
        status: 'paid',
        method: 'transfer',
        date: new Date(),
      });

      mockRequest.params = { id: student._id.toString() };

      await controller.getStudentDetails(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          name: 'Test Student',
          balance: 200,
          membershipType: 'premium',
          recentBookings: expect.arrayContaining([
            expect.objectContaining({ price: 50 }),
          ]),
        }),
      );
    });

    it('should return 404 if studentId is missing/orphan', async () => {
      const orphanId = new Types.ObjectId();
      await StudentTenantModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: orphanId,
        balance: 100,
      });

      mockRequest.params = { id: orphanId.toString() };

      await controller.getStudentDetails(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(404);
      expect(mockResponse.json).toHaveBeenCalledWith({
        error: 'Estudiante no encontrado en este centro',
      });
    });
  });

  describe('updateStudentBalance', () => {
    it('should add to student balance', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      await StudentTenantModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        balance: 100,
      });

      await PaymentModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        amount: 100,
        date: new Date(),
        status: 'paid',
        method: 'cash',
      });

      mockRequest.params = { id: student._id.toString() };
      mockRequest.body = { amount: 50, type: 'add', reason: 'Bonus' };

      await controller.updateStudentBalance(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          newBalance: 150,
        }),
      );

      const updated = await StudentTenantModel.findOne({ studentId: student._id });
      expect(updated?.balance).toBe(150);
    });

    it('should set student balance', async () => {
      const student = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Test Student',
        email: 'student@test.com',
        membershipType: 'basic',
      });

      await StudentTenantModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: student._id,
        balance: 100,
      });

      mockRequest.params = { id: student._id.toString() };
      mockRequest.body = { amount: 25, type: 'set', reason: 'Saldo corregido' };

      await controller.updateStudentBalance(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          newBalance: 25,
        }),
      );
    });
  });

  describe('balance traceability validation', () => {
    it.each([
      ['updateStudentBalance', { amount: 10, type: 'add' }],
      ['updateStudentBalance', { amount: 0, type: 'add', reason: 'Motivo' }],
      ['updateStudentBalance', { amount: -1, type: 'set', reason: 'Motivo' }],
      ['confirmManualPayment', {}],
      ['confirmManualPayment', { method: 'wallet' }],
      ['confirmBooking', {}],
      ['confirmBooking', { paymentStatus: 'paid' }],
    ] as const)('%s rejects %j', async (handler, body) => {
      mockRequest.params = { id: new Types.ObjectId().toString() };
      mockRequest.body = body;

      await controller[handler](mockRequest as Request, mockResponse as Response);

      expect(mockResponse.status).toHaveBeenCalledWith(400);
      expect(mockResponse.json).toHaveBeenCalledWith(expect.objectContaining({ success: false }));
    });

    it('credits the booking professor when the admin collects a booking', async () => {
      const professorId = new Types.ObjectId();
      const booking = await BookingModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId: new Types.ObjectId(),
        professorId,
        scheduleId: new Types.ObjectId(),
        serviceType: 'individual_class',
        price: 50,
        status: 'pending',
        bookingDate: new Date(),
      });
      mockRequest.params = { id: booking._id.toString() };
      mockRequest.body = { paymentStatus: 'paid', method: 'cash' };

      await controller.confirmBooking(mockRequest as Request, mockResponse as Response);

      const payment = await PaymentModel.findOne({ bookingId: booking._id });
      expect(payment?.professorId?.toString()).toBe(professorId.toString());
    });

    it('confirms a pending payment with method, note and collector from the token', async () => {
      const studentId = new Types.ObjectId();
      const payment = await PaymentModel.create({
        tenantId: new Types.ObjectId(tenantId),
        studentId,
        amount: 40,
        date: new Date(),
        status: 'pending',
        method: 'cash',
      });
      mockRequest.params = { id: payment._id.toString() };
      mockRequest.body = { method: 'transfer', note: 'Ref 1', collectedBy: 'intruso' };

      await controller.confirmManualPayment(mockRequest as Request, mockResponse as Response);

      const updated = await PaymentModel.findById(payment._id);
      expect(updated).toMatchObject({ status: 'paid', method: 'transfer', note: 'Ref 1', collectedBy: tenantAdminId });
      const movement = await BalanceMovementModel.findOne({ paymentId: payment._id });
      expect(movement).toMatchObject({
        type: 'manual_collection',
        amount: 40,
        balanceBefore: 0,
        balanceAfter: 40,
        createdBy: tenantAdminId,
      });
    });
  });

  describe('getDebtReport', () => {
    it('should return students with debt or pending payments', async () => {
      const tenantObjectId = new Types.ObjectId(tenantId);

      // Student 1: Recarga 100, Booking 150 -> Debt 50
      const student1 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Deudor 1',
        email: 'deudor1@test.com',
        membershipType: 'basic',
      });
      await StudentTenantModel.create({
        tenantId: tenantObjectId,
        studentId: student1._id,
        balance: -50, // This is a cache, we want the system to calculate it
      });
      await PaymentModel.create({
        tenantId: tenantObjectId,
        studentId: student1._id,
        amount: 100,
        status: 'paid',
        method: 'cash',
        date: new Date(),
      });
      await BookingModel.create({
        tenantId: tenantObjectId,
        studentId: student1._id,
        serviceType: 'court_rental',
        price: 150,
        status: 'completed',
        bookingDate: new Date(),
      });

      // Student 2: No debt, but has a pending payment
      const student2 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Deudor 2 (Pending)',
        email: 'deudor2@test.com',
        membershipType: 'basic',
      });
      await StudentTenantModel.create({
        tenantId: tenantObjectId,
        studentId: student2._id,
        balance: 0,
      });
      await PaymentModel.create({
        tenantId: tenantObjectId,
        studentId: student2._id,
        amount: 30000,
        status: 'pending',
        method: 'cash',
        date: new Date(),
      });

      // Student 3: Positive balance (Should not appear)
      const student3 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Sin Deuda',
        email: 'sindeuda@test.com',
        membershipType: 'basic',
      });
      await StudentTenantModel.create({
        tenantId: tenantObjectId,
        studentId: student3._id,
        balance: 50,
      });
      await PaymentModel.create({
        tenantId: tenantObjectId,
        studentId: student3._id,
        amount: 200,
        status: 'paid',
        method: 'cash',
        date: new Date(),
      });

      await controller.getDebtReport(mockRequest as Request, mockResponse as Response);

      expect(mockResponse.json).toHaveBeenCalledWith(
        expect.objectContaining({
          summary: expect.objectContaining({
            debtorCount: 2,
            totalDebt: 30050,
          }),
          debtors: expect.arrayContaining([
            expect.objectContaining({ name: 'Deudor 1', balance: -50 }),
            expect.objectContaining({ name: 'Deudor 2 (Pending)', pendingPaymentsAmount: 30000 }),
          ]),
        }),
      );

      // Verify that 'Sin Deuda' is not in the list
      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;
      const names = responseData.debtors.map((d: any) => d.name);
      expect(names).not.toContain('Sin Deuda');
    });

    it('should filter debtors by name search', async () => {
      const tenantObjectId = new Types.ObjectId(tenantId);

      const student1 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Juan Perez',
        email: 'juan@test.com',
        membershipType: 'basic',
      });
      await StudentTenantModel.create({
        tenantId: tenantObjectId,
        studentId: student1._id,
        balance: 0,
      });
      await BookingModel.create({
        tenantId: tenantObjectId,
        studentId: student1._id,
        serviceType: 'court_rental',
        price: 100,
        status: 'completed',
        bookingDate: new Date(),
      });

      const student2 = await StudentModel.create({
        authUserId: new Types.ObjectId(),
        name: 'Maria Lopez',
        email: 'maria@test.com',
        membershipType: 'basic',
      });
      await StudentTenantModel.create({
        tenantId: tenantObjectId,
        studentId: student2._id,
        balance: 0,
      });
      await BookingModel.create({
        tenantId: tenantObjectId,
        studentId: student2._id,
        serviceType: 'court_rental',
        price: 200,
        status: 'completed',
        bookingDate: new Date(),
      });

      mockRequest.query = { search: 'Maria' };

      await controller.getDebtReport(mockRequest as Request, mockResponse as Response);

      const responseData = (mockResponse.json as jest.Mock).mock.calls[0][0] as any;
      expect(responseData.debtors.length).toBe(1);
      expect(responseData.debtors[0].name).toBe('Maria Lopez');
    });
  });
});

