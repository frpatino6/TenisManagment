import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennis_management/core/widgets/app_logo.dart';

void main() {
  testWidgets('shows the app icon at the given size', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppLogo(size: 72)));

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/app_icon.png');
    expect(image.width, 72);
    expect(image.excludeFromSemantics, isTrue);
  });
}
