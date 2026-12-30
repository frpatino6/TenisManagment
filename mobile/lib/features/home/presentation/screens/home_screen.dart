import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../../core/widgets/frosted_group_panel.dart';
import '../../../../core/widgets/version_widget.dart';
import '../../../../core/widgets/update_check_wrapper.dart';
import '../widgets/active_center_button.dart';
import '../widgets/next_class_card.dart';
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
                    builder: (context) => SingleChildScrollView(
                      child: Column(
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
                            'Revisa tu conexión a internet e inténtalo de nuevo.',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const Gap(24),
                          OutlinedButton(
                            onPressed: () =>
                                ref.invalidate(authNotifierProvider),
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
      child: SafeArea(
        bottom: false,
        child: BackdropGroup(
          child: CustomScrollView(
            slivers: [
              SliverSafeArea(
                sliver: SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        UserProfileCard(
                          user: user,
                          onAccountTap: () => _showProfileMenu(context, ref),
                          footer: user.isProfessor
                              ? null
                              : const ActiveCenterButton(),
                        ),

                        if (!user.isProfessor) ...[
                          const Gap(16),
                          const NextClassCard(),
                        ],

                        const Gap(24),

                        FrostedGroupPanel(
                          title: 'Acciones Rápidas',
                          children: [QuickActionsGrid(user: user)],
                        ),

                        const Gap(24),

                        _buildFavoritesSection(context, ref),

                        const Gap(24),

                        Center(
                          child: FrostedPanel(
                            padding: const EdgeInsets.all(8),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: VersionBadge(
                                showBuildNumber: true,
                                margin: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ),

                        const Gap(24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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

    if (favoriteProfessors.isEmpty && favoriteTenants.isEmpty) {
      final preferences = ref.watch(preferencesNotifierProvider);
      if (preferences.isLoading) return _buildFavoritesLoadingState(context);
      if (preferences.hasError) return _buildFavoritesErrorState(context, ref);
      return _buildEmptyFavoritesState(context, ref);
    }

    return FrostedGroupPanel(
      title: 'Favoritos',
      icon: Icons.favorite,
      children: [
        if (favoriteProfessors.isNotEmpty)
          FavoriteProfessorCard(professor: favoriteProfessors.first),
        if (favoriteProfessors.isNotEmpty && favoriteTenants.isNotEmpty)
          const Divider(height: 8, indent: 16, endIndent: 16),
        if (favoriteTenants.isNotEmpty)
          FavoriteTenantCard(tenant: favoriteTenants.first),
      ],
    );
  }

  Widget _buildFavoritesLoadingState(BuildContext context) {
    return const FrostedGroupPanel(
      title: 'Favoritos',
      icon: Icons.favorite,
      children: [
        Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cargando tus favoritos…'),
              Gap(12),
              LinearProgressIndicator(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritesErrorState(BuildContext context, WidgetRef ref) {
    return FrostedGroupPanel(
      title: 'Favoritos',
      icon: Icons.favorite,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('No pudimos cargar tus favoritos.'),
              TextButton(
                onPressed: () => ref
                    .read(preferencesNotifierProvider.notifier)
                    .loadPreferences(),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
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
          OutlinedButton.icon(
            onPressed: () {
              context.push('/select-tenant');
            },
            icon: const Icon(Icons.business),
            label: const Text('Explorar centros'),
            style: FrostedPanel.buttonStyle(context, emphasized: true),
          ),
        ],
      ),
    );
  }
}
