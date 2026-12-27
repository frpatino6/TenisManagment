import { Types } from 'mongoose';
import { ClubPlayer, IClubPlayerRepository } from '../../domain/repositories/IClubPlayerRepository';
import { StudentModel } from '../database/models/StudentModel';
import { StudentTenantModel } from '../database/models/StudentTenantModel';

export class MongoClubPlayerRepository implements IClubPlayerRepository {
    async findActivePlayers(tenantId: string): Promise<ClubPlayer[]> {
        const memberships = await StudentTenantModel.find({
            tenantId: new Types.ObjectId(tenantId),
            isActive: true
        })
            .select('studentId')
            .lean();
        const students = await StudentModel.find({ _id: { $in: memberships.map(m => m.studentId) } })
            .select('authUserId name')
            .sort({ name: 1 })
            .lean();

        return students.map(student => ({ userId: student.authUserId.toString(), name: student.name }));
    }
}
