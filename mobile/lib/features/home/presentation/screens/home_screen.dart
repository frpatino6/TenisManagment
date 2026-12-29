import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/version_widget.dart';
import '../../../../core/widgets/update_check_wrapper.dart';
import '../widgets/user_profile_card.dart';
import '../widgets/quick_actions_grid.dart';
import '../widgets/favorite_professor_card.dart';
import '../widgets/favorite_tenant_card.dart';
import '../../../preferences/presentation/providers/preferences_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = ref.watch(authLoadingProvider);

    return UpdateCheckWrapper(
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const FrostedBackground(),
            authState.when(
              data: (user) {
                if (user == null) {
                  return const Center(
                    child: FrostedPanel(
                      margin: EdgeInsets.all(16),
                      padding: EdgeInsets.all(24),
                      child: Text('Usuario no encontrado'),
                    ),
                  );
                }

                return _buildHomeContent(context, user, isLoading, ref);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: FrostedPanel(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(24),
                  child: Builder(
                    builder: (context) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 64,
                          color: FrostedInk.of(context).danger,
                        ),
                        const Gap(16),
                        Text(
                          'Error al cargar el usuario.',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Gap(8),
                        Text(
                          error.toString(),
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const Gap(24),
                        OutlinedButton(
                          onPressed: () => ref.invalidate(authNotifierProvider),
                          style: FrostedPanel.buttonStyle(
                            context,
                            emphasized: true,
                          ),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent(
    BuildContext context,
    user,
    bool isLoading,
    WidgetRef ref,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: BackdropGroup(
        child: CustomScrollView(
          slivers: [
            SliverSafeArea(
              sliver: SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserProfileCard(
                        user: user,
                        header: _buildHeader(context, user, ref),
                      ).animate().slideY(begin: 0.1, end: 0),

                      const Gap(24),

                      // Favorites section
                      _buildFavoritesSection(
                        context,
                        ref,
                      ).animate().slideY(begin: 0.1, end: 0),

                      const Gap(24),

                      _buildSectionTitle(
                        context,
                        'Acciones Rápidas',
                      ).animate().slideX(begin: -0.1, end: 0),

                      const Gap(12),

                      QuickActionsGrid(
                        user: user,
                      ).animate().slideY(begin: 0.02, end: 0),

                      const Gap(24),

                      Center(
                        child: FrostedPanel(
                          padding: const EdgeInsets.all(8),
                          child: VersionBadge(
                            showBuildNumber: true,
                            margin: EdgeInsets.zero,
                          ),
                        ),
                      ).animate().slideY(begin: 0.1, end: 0),

                      const Gap(24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, user, WidgetRef ref) {
    return Builder(
      builder: (context) => Row(
        children: [
          if (Navigator.of(context).canPop()) const BackButton(),
          Icon(Icons.sports_tennis, color: FrostedInk.of(context).accent),
          const Gap(12),
          Expanded(
            child: Text(
              'Hola, ${user.name.split(' ').first}',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: FrostedInk.of(context).ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            onPressed: () => _showProfileMenu(context, ref),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context,
    String title, {
    IconData? icon,
  }) {
    return FrostedPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: BorderRadius.circular(18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: FrostedInk.of(context).danger, size: 24),
            const Gap(8),
          ],
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: FrostedInk.of(context).ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _showProfileMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: FrostedPanel(
          margin: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: FrostedInk.of(context).ink.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.person_outline,
                  color: FrostedInk.of(context).ink,
                ),
                title: const Text('Perfil'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO: Navigate to profile
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.business,
                  color: FrostedInk.of(context).ink,
                ),
                title: const Text('Cambiar Centro'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/select-tenant');
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.palette_outlined,
                  color: FrostedInk.of(context).ink,
                ),
                title: const Text('Tema'),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/theme-settings');
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.logout,
                  color: FrostedInk.of(context).danger,
                ),
                title: Text(
                  'Cerrar Sesión',
                  style: TextStyle(color: FrostedInk.of(context).danger),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _handleLogout(context, ref);
                },
              ),
              const Gap(12),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: FrostedPanel(
          padding: const EdgeInsets.all(24),
          child: Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cerrar sesión',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Gap(16),
                const Text('¿Estás seguro de que quieres cerrar sesión?'),
                const Gap(24),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: FrostedPanel.buttonStyle(context),
                      child: const Text('Cancelar'),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FrostedPanel.buttonStyle(
                        context,
                        emphasized: true,
                      ),
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(authNotifierProvider.notifier).signOut();
        if (context.mounted) {
          context.go('/login');
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error al cerrar sesión: $e')));
        }
      }
    }
  }

  Widget _buildFavoritesSection(BuildContext context, WidgetRef ref) {
    final favoriteProfessors = ref.watch(favoriteProfessorsProvider);
    final favoriteTenants = ref.watch(favoriteTenantsProvider);

    // Show empty state if no favorites
    if (favoriteProfessors.isEmpty && favoriteTenants.isEmpty) {
      return _buildEmptyFavoritesState(context, ref);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Favoritos', icon: Icons.favorite),
        const Gap(16),
        // Favorite Professor
        if (favoriteProfessors.isNotEmpty)
          FavoriteProfessorCard(professor: favoriteProfessors.first),
        // Favorite Tenant
        if (favoriteTenants.isNotEmpty)
          FavoriteTenantCard(tenant: favoriteTenants.first),
      ],
    );
  }

  Widget _buildEmptyFavoritesState(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return FrostedPanel(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Icons.favorite_border,
            size: 48,
            color: FrostedInk.of(context).ink,
          ),
          const Gap(16),
          Text(
            '¡Bienvenido!',
            style: theme.textTheme.titleLarge?.copyWith(
              color: FrostedInk.of(context).ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Gap(8),
          Text(
            'Agrega profesores y centros favoritos para acceder rápidamente a tus reservas',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: FrostedInk.of(context).ink,
            ),
            textAlign: TextAlign.center,
          ),
          const Gap(24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    context.push('/select-tenant');
                  },
                  icon: const Icon(Icons.business),
                  label: const Text('Explorar centros'),
                  style: FrostedPanel.buttonStyle(context),
                ),
              ),
              const Gap(12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    context.push('/book-class');
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Buscar profesores'),
                  style: FrostedPanel.buttonStyle(context, emphasized: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
