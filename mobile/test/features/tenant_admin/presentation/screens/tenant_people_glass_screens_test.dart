import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tennis_management/core/widgets/frosted_palette.dart';
import 'package:tennis_management/core/widgets/frosted_palette_provider.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_booking_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_config_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_professor_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/models/tenant_student_model.dart';
import 'package:tennis_management/features/tenant_admin/domain/repositories/tenant_admin_repository.dart';
import 'package:tennis_management/features/tenant_admin/presentation/providers/tenant_admin_provider.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_config_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_invite_professor_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_professor_details_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_professors_list_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_student_details_screen.dart';
import 'package:tennis_management/features/tenant_admin/presentation/screens/tenant_students_list_screen.dart';

class _MockRepository extends Mock implements TenantAdminRepository {}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  const professor = TenantProfessorModel(
    id: 'p1',
    name: 'maria fernanda rodriguez',
    email: 'maria.fernanda.rodriguez@clubdetenis.com',
    phone: '3000000000',
    specialties: ['Tenis'],
    hourlyRate: 50000,
    experienceYears: 3,
    isActive: true,
    bookingsCount: 2,
  );
  final booking = TenantBookingModel(
    id: 'b1',
    serviceType: 'individual_class',
    status: 'confirmed',
    paymentStatus: 'paid',
    price: 50000,
    date: DateTime(2026, 1, 5),
    startTime: DateTime(2026, 1, 5, 10),
    endTime: DateTime(2026, 1, 5, 11),
    student: StudentInfo(id: 's1', name: 'Ana', email: 'ana@test.com'),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
  final student = TenantStudentDetailsModel(
    id: 's1',
    name: 'Ana',
    email: 'ana@test.com',
    membershipType: 'basic',
    balance: -10000,
    isActive: true,
    joinedAt: DateTime(2026),
    recentBookings: [booking],
  );

  for (final brightness in Brightness.values) {
    Future<void> pump(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _MockRepository();
      when(
        () => repository.getStudentDetails('s1'),
      ).thenAnswer((_) async => student);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            frostedPaletteProvider.overrideWithValue(FrostedPalette.admin),
            tenantAdminRepositoryProvider.overrideWithValue(repository),
            tenantInfoProvider.overrideWith(
              (ref) async => const TenantConfigModel(
                id: 't1',
                name: 'Club',
                slug: 'club',
                isActive: true,
              ),
            ),
            tenantProfessorsProvider.overrideWith((ref) async => [professor]),
            tenantStudentsProvider.overrideWith(
              (ref) async => TenantStudentsResponse(
                students: [student],
                pagination: StudentPagination(
                  total: 1,
                  page: 1,
                  limit: 10,
                  pages: 1,
                ),
              ),
            ),
            professorBookingsProvider.overrideWith(
              (ref, id) async => [booking],
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: screen,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    group(brightness.name, () {
      testWidgets('config', (tester) async {
        await pump(tester, const TenantConfigScreen());
        expect(find.text('Información Básica'), findsOneWidget);
      });

      testWidgets('invite professor', (tester) async {
        await pump(tester, const TenantInviteProfessorScreen());
        expect(find.text('Enviar Invitación'), findsOneWidget);
      });

      testWidgets('professor details tabs and edit sheet', (tester) async {
        await pump(
          tester,
          const TenantProfessorDetailsScreen(professorId: 'p1'),
        );
        await tester.scrollUntilVisible(
          find.text('Editar Perfil'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Editar Perfil'));
        await tester.pumpAndSettle();
        expect(find.text('Guardar Cambios'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await pump(
          tester,
          const TenantProfessorDetailsScreen(professorId: 'p1'),
        );
        await tester.tap(find.text('Agenda'));
        await tester.pumpAndSettle();
        expect(find.text('Confirmada'), findsOneWidget);
        await tester.tap(find.text('Estadísticas'));
        await tester.pumpAndSettle();
        expect(find.text('Total Reservas'), findsOneWidget);
      });

      testWidgets('professors list', (tester) async {
        await pump(tester, const TenantProfessorsListScreen());
        expect(find.text('Maria Fernanda Rodriguez'), findsOneWidget);
      });

      testWidgets('student details and balance dialog', (tester) async {
        await pump(tester, const TenantStudentDetailsScreen(studentId: 's1'));
        expect(find.text('Reservas Recientes'), findsOneWidget);
        expect(find.text('BÁSICO'), findsOneWidget);
        expect(find.text('CONFIRMADA'), findsOneWidget);
        await tester.tap(find.text('Ajustar'));
        await tester.pumpAndSettle();
        expect(find.text('Ajustar Balance'), findsOneWidget);
      });

      testWidgets('students list', (tester) async {
        await pump(tester, const TenantStudentsListScreen());
        expect(find.text('Ana'), findsOneWidget);
      });
    });
  }
}
