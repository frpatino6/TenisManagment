/**
 * Caché en memoria del estado de activación de clubes con TTL corto.
 * El estado se invalida al actualizar el club para que suspender corte el
 * acceso de inmediato y reactivar lo restaure sin esperar el TTL.
 */
export const TENANT_STATUS_CACHE_TTL_MS = 60_000;

interface TenantStatusCacheEntry {
  isActive: boolean;
  expiresAt: number;
}

const tenantStatusCache = new Map<string, TenantStatusCacheEntry>();

export function getCachedTenantStatus(tenantId: string): boolean | undefined {
  const cached = tenantStatusCache.get(tenantId);
  if (!cached || cached.expiresAt <= Date.now()) {
    return undefined;
  }
  return cached.isActive;
}

export function setCachedTenantStatus(tenantId: string, isActive: boolean): void {
  tenantStatusCache.set(tenantId, {
    isActive,
    expiresAt: Date.now() + TENANT_STATUS_CACHE_TTL_MS,
  });
}

export function invalidateTenantStatusCache(tenantId?: string): void {
  if (tenantId) {
    tenantStatusCache.delete(tenantId);
    return;
  }
  tenantStatusCache.clear();
}
