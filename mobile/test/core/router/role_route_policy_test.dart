import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/router/role_route_policy.dart';

void main() {
  group('RoleRoutePolicy', () {
    test('should send super_admin to the owner account screen', () {
      for (final path in ['/home', '/login', '/tournaments', '/book-court']) {
        expect(
          RoleRoutePolicy.redirectFor('super_admin', path),
          RoleRoutePolicy.ownerPanelPath,
        );
      }
      expect(
        RoleRoutePolicy.redirectFor('super_admin', '/owner-panel'),
        isNull,
      );
      expect(
        RoleRoutePolicy.redirectFor('super_admin', '/owner-account'),
        isNull,
      );
    });

    test('should keep the owner panel closed to other roles', () {
      for (final role in ['student', 'professor', 'tenant_admin']) {
        expect(
          RoleRoutePolicy.redirectFor(role, '/owner-panel'),
          RoleRoutePolicy.homeFor(role),
        );
      }
    });

    test('should redirect each role away from other roles screens', () {
      const cases = [
        ('student', '/professor-home', '/home'),
        ('student', '/manage-schedules', '/home'),
        ('student', '/tenant-admin-home/payments', '/home'),
        ('student', '/tournaments/create', '/home'),
        ('professor', '/home', '/professor-home'),
        ('professor', '/book-court', '/professor-home'),
        ('professor', '/tournaments/1/edit', '/professor-home'),
        ('tenant_admin', '/my-balance', '/tenant-admin-home'),
        ('tenant_admin', '/select-tenant', '/tenant-admin-home'),
      ];

      for (final (role, path, home) in cases) {
        expect(RoleRoutePolicy.redirectFor(role, path), home, reason: path);
      }
    });

    test('should allow the screens of each role', () {
      const cases = [
        ('student', '/home'),
        ('student', '/professor/1/schedules'),
        ('student', '/student/payments/history'),
        ('student', '/tournaments/1/bracket/2'),
        ('professor', '/student-profile/1'),
        ('professor', '/analytics-dashboard'),
        ('tenant_admin', '/tenant-admin-home/courts/create'),
        ('tenant_admin', '/tournaments/create'),
        ('tenant_admin', '/theme-settings'),
      ];

      for (final (role, path) in cases) {
        expect(RoleRoutePolicy.redirectFor(role, path), isNull, reason: path);
      }
    });
  });

  test('should allow every club role to open the ranking', () {
    for (final role in ['student', 'professor', 'tenant_admin']) {
      expect(RoleRoutePolicy.redirectFor(role, '/ranking'), isNull);
    }
  });
}
