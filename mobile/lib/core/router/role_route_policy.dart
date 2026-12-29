/// Qué pantallas puede abrir cada rol.
abstract final class RoleRoutePolicy {
  static const ownerAccountPath = '/owner-account';
  static const ownerPanelPath = '/owner-panel';

  static const _public = ['/login', '/register'];

  static const _student = [
    '/home',
    '/book-class',
    '/book-court',
    '/professor',
    '/confirm-booking',
    '/my-bookings',
    '/student',
    '/recent-activity',
    '/my-balance',
    '/request-service',
    '/select-tenant',
  ];

  static const _professor = [
    '/professor-home',
    '/create-schedule',
    '/manage-schedules',
    '/pricing-config',
    '/edit-profile',
    '/students-list',
    '/student-profile',
    '/analytics-dashboard',
    '/select-tenant',
  ];

  static const _members = ['/theme-settings', '/ranking', '/tournaments'];

  static String homeFor(String role) => switch (role) {
    'super_admin' => ownerPanelPath,
    'tenant_admin' => '/tenant-admin-home',
    'professor' => '/professor-home',
    _ => '/home',
  };

  /// Devuelve a dónde redirigir, o `null` si el rol puede abrir [path].
  static String? redirectFor(String role, String path) {
    if (role == 'super_admin') {
      return path == ownerPanelPath || path == ownerAccountPath
          ? null
          : ownerPanelPath;
    }
    if (_public.contains(path)) return null;

    final isTournamentEditor =
        path == '/tournaments/create' ||
        (path.startsWith('/tournaments/') &&
            (path.endsWith('/edit') || path.endsWith('/groups/config')));
    if (isTournamentEditor && role != 'tenant_admin') return homeFor(role);

    final allowed = switch (role) {
      'tenant_admin' => [
        ..._members,
        '/tenant-admin-home',
        '/tenant-admin/onboarding',
      ],
      'professor' => [..._members, ..._professor],
      _ => [..._members, ..._student],
    };
    final isAllowed = allowed.any(
      (route) => path == route || path.startsWith('$route/'),
    );
    return isAllowed ? null : homeFor(role);
  }
}
