import { Lead, LeadStatus } from '../../domain/entities/Lead';
import { LeadManagementRepository, LeadPage } from '../../domain/repositories/LeadManagementRepository';
import { LeadDocument, LeadModel } from '../database/models/LeadModel';

const toEntity = (doc: LeadDocument): Lead => ({
  id: doc._id.toString(),
  clubName: doc.clubName,
  contactName: doc.contactName,
  email: doc.email,
  phone: doc.phone,
  status: doc.status,
  createdAt: doc.createdAt,
  updatedAt: doc.updatedAt,
});

export class MongoLeadManagementRepository implements LeadManagementRepository {
  async list(status: LeadStatus | undefined, page: number, limit: number): Promise<LeadPage> {
    const filter = status ? { status } : {};
    const [docs, total] = await Promise.all([
      LeadModel.find(filter)
        .sort({ createdAt: -1, _id: -1 })
        .skip((page - 1) * limit)
        .limit(limit),
      LeadModel.countDocuments(filter),
    ]);
    return { items: docs.map(toEntity), total };
  }

  async updateStatus(id: string, status: LeadStatus): Promise<Lead | null> {
    const doc = await LeadModel.findByIdAndUpdate(id, { $set: { status } }, { new: true });
    return doc ? toEntity(doc) : null;
  }
}
