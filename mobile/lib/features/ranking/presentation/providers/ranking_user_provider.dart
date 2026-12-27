import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/domain/models/user_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Usuario con sesión para el ranking. Prefiere el que ya usa la navegación,
/// que está resuelto al llegar al inicio.
final rankingUserProvider = Provider<UserModel?>(
  (ref) =>
      ref.watch(authNotifierProvider).value ?? ref.watch(currentUserProvider),
);
