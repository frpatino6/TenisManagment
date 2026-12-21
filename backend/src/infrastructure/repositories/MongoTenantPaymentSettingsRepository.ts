import { TenantModel } from '../database/models/TenantModel';
import {
  StoredPaymentsSettings,
  TenantPaymentSettingsRepository,
  TenantPaymentsSnapshot,
} from '../../domain/repositories/TenantPaymentSettingsRepository';

export class MongoTenantPaymentSettingsRepository implements TenantPaymentSettingsRepository {
  async findPaymentsById(tenantId: string): Promise<TenantPaymentsSnapshot | null> {
    const tenant = await TenantModel.findById(tenantId).lean();
    if (!tenant) return null;
    return {
      tenantId: tenant._id.toString(),
      payments: tenant.config?.payments as StoredPaymentsSettings | undefined,
    };
  }

  async updatePayments(
    tenantId: string,
    payments: StoredPaymentsSettings,
  ): Promise<TenantPaymentsSnapshot | null> {
    const tenant = await TenantModel.findByIdAndUpdate(
      tenantId,
      { $set: { 'config.payments': payments } },
      { new: true, runValidators: true },
    ).lean();
    if (!tenant) return null;
    return {
      tenantId: tenant._id.toString(),
      payments: tenant.config?.payments as StoredPaymentsSettings | undefined,
    };
  }
}
