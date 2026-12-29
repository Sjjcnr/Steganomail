import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:steganomail/main.dart';

void main() {
  testWidgets('Steganomail renders all 4 Cyber-Vault tabs cleanly', (tester) async {
    tester.view.physicalSize = const Size(412, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SteganomailApp());
    await tester.pumpAndSettle();

    expect(find.text('STEGANOMAIL'), findsOneWidget);
    expect(find.text('AES-256-GCM AEAD'), findsOneWidget);
    expect(find.text('RSA-2048 OAEP'), findsOneWidget);
    expect(find.text('PRNG Seeded Scatter'), findsOneWidget);
    expect(find.text('Encrypt & Scatter Embed'), findsOneWidget);

    await tester.tap(find.text('Asymmetric'));
    await tester.pumpAndSettle();
    expect(find.text('Hybrid Encrypt & Embed'), findsOneWidget);

    await tester.tap(find.text('RSA Keys'));
    await tester.pumpAndSettle();
    expect(find.text('Generate Keypair'), findsOneWidget);

    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Cross-Platform Desktop Compatibility'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
