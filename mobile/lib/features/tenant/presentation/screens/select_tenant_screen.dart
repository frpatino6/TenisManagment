import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/providers/tenant_suspension_provider.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/timeouts.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/services/tenant_service.dart' as tenant_domain;
import '../../domain/models/tenant_model.dart';
import '../../../preferences/presentation/providers/preferences_provider.dart';
import '../../../../core/widgets/web_image.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../widgets/tenant_directory_section.dart';
import '../../../preferences/domain/models/user_preferences_model.dart';

/// Screen for selecting a tenant (center)
///
/// Allows users to:
/// - View list of available tenants
/// - Search by code/slug
/// - Select a tenant to set as active
/// - Mark tenants as favorites
class SelectTenantScreen extends ConsumerStatefulWidget {
  const SelectTenantScreen({super.key});

  @override
  ConsumerState<SelectTenantScreen> createState() => _SelectTenantScreenState();
}

class _SelectTenantScreenState extends ConsumerState<SelectTenantScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  List<TenantModel> _allTenants = [];
  List<TenantModel> _filteredTenants = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadTenants();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _loadTenants() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(tenant_domain.tenantDomainServiceProvider);
      final available = await service.getAvailableTenants();
      var mine = <TenantModel>[];
      try {
        mine = await service.getMyTenants();
      } catch (_) {
        mine = const [];
      }
      final merged = <String, TenantModel>{
        for (final tenant in available) tenant.id: tenant,
        for (final tenant in mine) tenant.id: tenant,
      };
      final tenants = merged.values.toList();

      setState(() {
        _allTenants = tenants;
        _filteredTenants = tenants;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error al cargar centros: ${e.toString()}';
          _isLoading = false;
        });
      }
    }
  }

  void _filterTenants(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredTenants = _allTenants;
        _isSearching = false;
      } else {
        _isSearching = true;
        _filteredTenants = _allTenants
            .where(
              (tenant) =>
                  tenant.name.toLowerCase().contains(query.toLowerCase()) ||
                  tenant.slug.toLowerCase().contains(query.toLowerCase()) ||
                  tenant.id.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  Future<void> _selectTenant(TenantModel tenant) async {
    if (!tenant.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este centro no está activo')),
      );
      return;
    }

    try {
      ref.read(tenantSuspendedProvider.notifier).clear();
      await ref.read(tenantNotifierProvider.notifier).setTenant(tenant.id);
      ref.invalidate(preferencesNotifierProvider);

      if (mounted) {
        // Navigate to home based on user role
        final user = ref.read(authStateProvider).value;
        if (user != null) {
          final route = user.role == 'professor' ? '/professor-home' : '/home';
          context.go(route);
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al seleccionar centro: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _toggleFavoriteTenant(TenantModel tenant) async {
    // The heart button toggles favorite status
    // Only ONE center can be favorite at a time
    // It should NOT navigate
    try {
      // Check if this tenant is already a favorite
      final isFavorite = ref
          .read(preferencesNotifierProvider)
          .when(
            data: (preferences) =>
                preferences.favoriteTenants.any((t) => t.id == tenant.id),
            loading: () => false,
            error: (error, stackTrace) => false,
          );

      if (isFavorite) {
        // Remove from favorites - this will clear all favorites
        await ref
            .read(preferencesNotifierProvider.notifier)
            .removeFavoriteTenant(tenant.id);

        // Check if this was the active tenant
        final currentTenantId = ref.read(currentTenantIdProvider);
        if (currentTenantId == tenant.id) {
          // Clear the active tenant since it's no longer a favorite
          await ref.read(tenantNotifierProvider.notifier).clearTenant();
        }

        // Invalidate to reload state
        ref.invalidate(preferencesNotifierProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Centro ${tenant.name} eliminado de favoritos'),
              duration: Timeouts.snackbarSuccess,
            ),
          );
        }
      } else {
        // Add as favorite - this will make it the ONLY favorite
        // Use setTenant backend call to ensure it's the only one
        final service = ref.read(tenantServiceProvider);
        final success = await service.setTenant(tenant.id);

        if (success) {
          // Update tenant state directly without going through loading state
          // This prevents router from redirecting to login/dashboard
          ref
              .read(tenantNotifierProvider.notifier)
              .updateTenantDirectly(tenant.id);
        }

        // Invalidate to reload favorites (this will update the heart icon)
        ref.invalidate(preferencesNotifierProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Centro ${tenant.name} agregado a favoritos'),
              duration: Timeouts.snackbarSuccess,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _selectJoinedTenant(String tenantId) async {
    await _loadTenants();
    for (final tenant in _allTenants) {
      if (tenant.id == tenantId && mounted) {
        await _selectTenant(tenant);
        break;
      }
    }
  }

  Future<void> _searchByCode(String code) async {
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingresa un código')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(tenant_domain.tenantDomainServiceProvider);
      final tenantId = await service.joinTenantByCode(code.trim());
      if (tenantId == null) {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Código de centro no válido'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
        return;
      }

      _codeController.clear();
      await _selectJoinedTenant(tenantId);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error al unirse al centro: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTenantId = ref.watch(currentTenantIdProvider);
    final favoriteTenants = ref.watch(favoriteTenantsProvider);

    return FrostedScaffold(
      title: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Seleccionar Centro'),
      ),
      actions: [
        if (currentTenantId != null)
          IconButton(
            icon: const Icon(Icons.check_circle),
            tooltip: 'Centro seleccionado',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ya tienes un centro seleccionado'),
                  duration: Timeouts.snackbarSuccess,
                ),
              );
            },
          ),
        IconButton(
          icon: const Icon(Icons.logout),
          tooltip: 'Cerrar sesión',
          onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
        ),
      ],
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: FrostedSurface(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(12),
                child: Builder(builder: _buildSearch),
              ),
            ),
            Builder(
              builder: (context) =>
                  _buildContent(context, currentTenantId, favoriteTenants),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(14) > 16;
    final codeField = TextField(
      controller: _codeController,
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(
        hintText: 'Ingresar código del centro',
        hintMaxLines: 2,
        prefixIcon: Icon(Icons.qr_code),
      ),
      onSubmitted: _searchByCode,
    );
    final joinButton = ElevatedButton.icon(
      onPressed: () => _searchByCode(_codeController.text),
      icon: const Icon(Icons.login),
      label: const Text('Unirme'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Buscar entre tus centros',
            hintMaxLines: 2,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      _filterTenants('');
                    },
                  )
                : null,
          ),
          onChanged: _filterTenants,
        ),
        const SizedBox(height: 12),
        if (isLargeText) ...[
          codeField,
          const SizedBox(height: 8),
          joinButton,
        ] else
          Row(
            children: [
              Expanded(child: codeField),
              const SizedBox(width: 8),
              joinButton,
            ],
          ),
      ],
    );
  }

  Widget _buildStateCard(List<Widget> children) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FrostedSurface(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    String? currentTenantId,
    List<FavoriteTenant> favoriteTenants,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_isLoading) {
      return _buildStateCard(const [CircularProgressIndicator()]);
    }
    if (_errorMessage != null) {
      return _buildStateCard([
        Icon(Icons.error_outline, size: 64, color: colors.error),
        const SizedBox(height: 16),
        Text(
          _errorMessage!,
          style: TextStyle(color: colors.error),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _loadTenants,
          child: const Text('Reintentar'),
        ),
      ]);
    }
    if (_filteredTenants.isEmpty && !_isSearching) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        sliver: SliverToBoxAdapter(
          child: TenantDirectorySection(onJoined: _selectJoinedTenant),
        ),
      );
    }
    if (_filteredTenants.isEmpty) {
      return _buildStateCard([
        const Icon(Icons.search_off, size: 64),
        const SizedBox(height: 16),
        Text(
          'No se encontraron centros',
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Intenta con otro término de búsqueda',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ]);
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      sliver: SliverList.builder(
        itemCount: _filteredTenants.length + (_isSearching ? 0 : 1),
        itemBuilder: (context, index) {
          if (index == _filteredTenants.length) {
            return TenantDirectorySection(
              onJoined: _selectJoinedTenant,
              hasLinkedClubs: true,
              excludeIds: _allTenants.map((t) => t.id).toSet(),
            );
          }
          final tenant = _filteredTenants[index];
          final isSelected = currentTenantId == tenant.id;
          final isFavorite = favoriteTenants.any((t) => t.id == tenant.id);

          return FrostedSurface(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              tileColor: isSelected ? colors.primaryContainer : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              leading: CircleAvatar(
                backgroundColor: colors.primary,
                child: tenant.logo != null
                    ? ClipOval(
                        child: WebImage(
                          imageUrl: tenant.logo!,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.business,
                              color: colors.onPrimary,
                            );
                          },
                        ),
                      )
                    : Icon(Icons.business, color: colors.onPrimary),
              ),
              title: Text(
                tenant.name,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Código: ${tenant.slug}'),
                  if (tenant.isSuspended)
                    Text(
                      AppStrings.clubSuspended,
                      style: TextStyle(
                        color: colors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite
                          ? colors.error
                          : colors.onSurfaceVariant,
                      size: 24,
                    ),
                    onPressed: () => _toggleFavoriteTenant(tenant),
                    tooltip: isFavorite
                        ? 'Eliminar de favoritos'
                        : 'Agregar a favoritos',
                  ),
                  if (isSelected)
                    Icon(Icons.check_circle, color: colors.primary)
                  else
                    const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () => _selectTenant(tenant),
            ),
          );
        },
      ),
    );
  }
}
