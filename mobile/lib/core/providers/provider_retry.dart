import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exceptions/tenant_suspended_exception.dart';

/// Retry policy for all providers: never retry a suspended club response.
Duration? appProviderRetry(int retryCount, Object error) {
  if (TenantSuspendedException.isTenantSuspended(error)) {
    return null;
  }
  return ProviderContainer.defaultRetry(retryCount, error);
}
