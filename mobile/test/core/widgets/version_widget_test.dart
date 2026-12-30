import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tennis_management/core/widgets/version_widget.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Tennis Management',
      packageName: 'com.tennis.management',
      version: '9.8.7',
      buildNumber: '42',
      buildSignature: '',
    );
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
    await tester.pumpAndSettle();
  }

  group('VersionWidget', () {
    testWidgets('should display the package version', (tester) async {
      await pump(tester, const VersionWidget());

      expect(find.text('v9.8.7'), findsOneWidget);
    });

    testWidgets('should display the build number', (tester) async {
      await pump(tester, const VersionWidget(showBuildNumber: true));

      expect(find.text('v9.8.7 (Build 42)'), findsOneWidget);
    });

    testWidgets('should display full info', (tester) async {
      await pump(
        tester,
        const VersionWidget(showFullInfo: true, showBuildNumber: true),
      );

      expect(find.text('Versión v9.8.7'), findsOneWidget);
      expect(find.text('Build 42'), findsOneWidget);
    });
  });

  group('VersionBadge', () {
    testWidgets('should display the package version and build', (tester) async {
      await pump(tester, const VersionBadge(showBuildNumber: true));

      expect(find.text('v9.8.7'), findsOneWidget);
      expect(find.text('Build 42'), findsOneWidget);
    });
  });
}
