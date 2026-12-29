import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import 'frosted_palette.dart';

FrostedPalette frostedPaletteForRole(String? role) {
  return switch (role) {
    'professor' => FrostedPalette.professor,
    'tenant_admin' => FrostedPalette.admin,
    'super_admin' => FrostedPalette.owner,
    _ => FrostedPalette.student,
  };
}

final frostedPaletteProvider = Provider<FrostedPalette>(
  (ref) => frostedPaletteForRole(
    ref.watch(authNotifierProvider.select((state) => state.value?.role)),
  ),
);
