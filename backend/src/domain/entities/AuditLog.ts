export type AuditAction =
  | 'tenant.activated'
  | 'tenant.deactivated'
  | 'tenant.payment_settings_updated';

export type AuditTargetType = 'tenant';

export interface AuditLog {
  id: string;
  actorId: string;
  action: AuditAction;
  targetType: AuditTargetType;
  targetId: string;
  meta: Record<string, unknown>;
  createdAt: Date;
}
