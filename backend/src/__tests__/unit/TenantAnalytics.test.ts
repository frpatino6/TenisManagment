
import { Request, Response } from 'express';
import { TenantAdminController } from '../../application/controllers/TenantAdminController';
import { TenantService } from '../../application/services/TenantService';
import { PaymentModel } from '../../infrastructure/database/models/PaymentModel';
import { BookingModel } from '../../infrastructure/database/models/BookingModel';
import { CourtModel } from '../../infrastructure/database/models/CourtModel';
import { Types } from 'mongoose';

// Mocks
jest.mock('../../application/services/TenantService');
jest.mock('../../infrastructure/database/models/PaymentModel');
jest.mock('../../infrastructure/database/models/BookingModel');
jest.mock('../../infrastructure/database/models/CourtModel');
jest.mock('../../infrastructure/database/models/TenantAdminModel');
jest.mock('../../infrastructure/database/models/ProfessorTenantModel');
jest.mock('../../infrastructure/database/models/StudentTenantModel');
jest.mock('../../infrastructure/services/Logger');

describe('TenantAdminController - Analytics', () => {
    let controller: TenantAdminController;
    let mockTenantService: jest.Mocked<TenantService>;
    let req: Partial<Request>;
    let res: Partial<Response>;
    let jsonMock: jest.Mock;

    beforeEach(() => {
        mockTenantService = new TenantService() as any;
        controller = new TenantAdminController(mockTenantService);
        jsonMock = jest.fn();
        res = {
            status: jest.fn().mockReturnThis(),
            json: jsonMock,
        };
        req = {
            tenantId: '507f1f77bcf86cd799439011',
            query: { period: 'month' }
        } as any;
        jest.clearAllMocks();
    });

    describe('getAnalyticsOverview', () => {
        it('should count only collected payments as revenue', async () => {
            const now = new Date(Date.now() - 1000);

            // Mock Data
            const mockPayments = [
                {
                    _id: new Types.ObjectId(),
                    amount: 100,
                    status: 'paid',
                    date: now,
                    bookingId: new Types.ObjectId('507f1f77bcf86cd799439012')
                },
                {
                    _id: new Types.ObjectId(),
                    amount: 50,
                    status: 'pending',
                    date: now,
                    bookingId: new Types.ObjectId('507f1f77bcf86cd799439013')
                }
            ];

            const mockBookings = [
                {
                    _id: new Types.ObjectId('507f1f77bcf86cd799439012'),
                    status: 'confirmed',
                    createdAt: now,
                    bookingDate: now,
                    studentId: new Types.ObjectId(),
                    serviceType: 'individual_class',
                    price: 150 // Not used for revenue if paid, but good practice
                },
                {
                    _id: new Types.ObjectId('507f1f77bcf86cd799439013'),
                    status: 'completed',
                    createdAt: now,
                    bookingDate: now,
                    studentId: new Types.ObjectId(),
                    serviceType: 'group_class',
                    price: 50
                }
            ];

            // Setup Mocks
            (PaymentModel.find as jest.Mock).mockImplementation((filter: { status: string; date: { $gte: Date; $lte: Date } }) => ({
                lean: jest.fn().mockResolvedValue(mockPayments.filter(
                    p => p.status === filter.status && p.date >= filter.date.$gte && p.date <= filter.date.$lte
                ))
            }));

            // Need to mock BookingModel.find twice or generic enough
            // 1. for fetching bookings in date range (metrics)
            // 2. for fetching all bookings (charts/cross-check)
            (BookingModel.find as jest.Mock).mockReturnValue({
                select: jest.fn().mockReturnThis(),
                lean: jest.fn().mockResolvedValue(mockBookings)
            });

            (CourtModel.countDocuments as jest.Mock).mockResolvedValue(2);

            // Execute based on request
            await controller.getAnalyticsOverview(req as Request, res as Response);

            // Verify
            expect(jsonMock).toHaveBeenCalled();
            const responseData = jsonMock.mock.calls[0][0];

            const revenueMetric = responseData.metrics.find((m: any) => m.title === 'Ingresos del Período');
            expect(revenueMetric.value).toBe('$100');

            // Verify Charts presence
            expect(responseData.charts).toBeDefined();
            expect(responseData.charts.length).toBe(2);
            expect(responseData.charts[0].title).toBe('Ingresos'); // Revenue chart
        });
    });
});
