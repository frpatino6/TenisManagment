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
import '../widgets/tenant_directory_section.dart';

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
        const SnackBar(
          content: Text('Este centro no está activo'),
          backgroundColor: Colors.orange,
        ),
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
            backgroundColor: Colors.red,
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
            backgroundColor: Colors.red,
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
        const SnackBar(
          content: Text('Por favor ingresa un código'),
          backgroundColor: Colors.orange,
        ),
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
            const SnackBar(
              content: Text('Código de centro no válido'),
              backgroundColor: Colors.red,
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar Centro'),
        actions: [
          if (currentTenantId != null)
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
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
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar entre tus centros',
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
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: _filterTenants,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Ingresar código del centro',
                          prefixIcon: const Icon(Icons.qr_code),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onSubmitted: _searchByCode,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () => _searchByCode(_codeController.text),
                      icon: const Icon(Icons.login),
                      label: const Text('Unirme'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadTenants,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  )
                : _filteredTenants.isEmpty && !_isSearching
                ? SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TenantDirectorySection(
                      onJoined: _selectJoinedTenant,
                    ),
                  )
                : _filteredTenants.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No se encontraron centros',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Intenta con otro término de búsqueda',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      final isFavorite = favoriteTenants.any(
                        (t) => t.id == tenant.id,
                      );

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: isSelected ? 4 : 2,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            child: tenant.logo != null
                                ? ClipOval(
                                    child: WebImage(
                                      imageUrl: tenant.logo!,
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return const Icon(
                                              Icons.business,
                                              color: Colors.white,
                                            );
                                          },
                                    ),
                                  )
                                : const Icon(
                                    Icons.business,
                                    color: Colors.white,
                                  ),
                          ),
                          title: Text(
                            tenant.name,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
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
                                    color: Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Favorite button
                              IconButton(
                                icon: Icon(
                                  isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isFavorite ? Colors.red : Colors.grey,
                                  size: 24,
                                ),
                                onPressed: () => _toggleFavoriteTenant(tenant),
                                tooltip: isFavorite
                                    ? 'Eliminar de favoritos'
                                    : 'Agregar a favoritos',
                              ),
                              // Selection indicator
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                )
                              else
                                const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: () => _selectTenant(tenant),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
