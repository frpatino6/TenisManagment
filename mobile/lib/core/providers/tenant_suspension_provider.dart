import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the message shown when the current club is suspended
class TenantSuspendedNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String message) {
    state = message;
  }

  void clear() {
    state = null;
  }
}

final tenantSuspendedProvider =
    NotifierProvider<TenantSuspendedNotifier, String?>(
      TenantSuspendedNotifier.new,
    );
