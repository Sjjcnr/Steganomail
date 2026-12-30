import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steganomail/main.dart';
import 'package:steganomail/widgets/vault_components.dart';

Future<void> _scrollTo(
  WidgetTester tester,
  Finder target, {
  required Type inView,
  double delta = 220,
}) async {
  final scrollable = find.descendant(
    of: find.byType(inView),
    matching: find.byType(Scrollable),
  );
  await tester.scrollUntilVisible(
    target,
    delta,
    scrollable: scrollable.first,
  );
  await tester.pumpAndSettle();
}

void main() {
  const engineChannel = MethodChannel('com.sjjcnr.steganomail/engine');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(engineChannel, null);
  });

  for (final size in const [Size(412, 915), Size(360, 800)]) {
    testWidgets(
      'Renders all 4 v2.2.1 tabs cleanly at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const SteganomailApp());
        await tester.pumpAndSettle();

        expect(find.text('STEGANOMAIL'), findsOneWidget);
        expect(find.text('SecOps Cryptovault · v2.2.1'), findsOneWidget);
        expect(find.text('AES-256-GCM'), findsOneWidget);
        expect(find.text('RSA-2048 OAEP'), findsOneWidget);
        expect(find.text('MT19937 PRNG'), findsOneWidget);
        expect(find.textContaining('SYSTEM READY'), findsNothing);

        // Symmetric view: live UTF-8 byte counter, password eye toggle, CTA below fold
        expect(find.text('0 B'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter confidential text to encrypt & hide...'),
          'hi €',
        );
        await tester.pump();
        expect(find.text('6 B'), findsOneWidget); // 3 ASCII + 3-byte UTF-8 euro

        await _scrollTo(
          tester,
          find.text('Encrypt & Scatter Embed'),
          inView: SymmetricVaultView,
        );
        expect(find.text('Encrypt & Scatter Embed'), findsOneWidget);

        await tester.tap(find.byTooltip('Show password'));
        await tester.pump();
        expect(find.byTooltip('Hide password'), findsOneWidget);

        // Scroll back to top for mode/media toggles
        await _scrollTo(
          tester,
          find.text('WAV Audio'),
          inView: SymmetricVaultView,
          delta: -220,
        );
        await tester.tap(find.text('WAV Audio'));
        await tester.pumpAndSettle();
        expect(find.text('Lossless PCM WAV Carrier'), findsOneWidget);

        await tester.tap(find.text('Extract & Verify'));
        await tester.pumpAndSettle();
        expect(find.text('Extract & Verify Tag'), findsOneWidget);
        expect(find.text('Secret Message'), findsNothing);

        // Asymmetric view
        await tester.tap(find.text('Asymmetric'));
        await tester.pumpAndSettle();
        expect(find.text('Recipient Public Key (.pem)'), findsOneWidget);
        await _scrollTo(
          tester,
          find.text('Hybrid Encrypt & Embed'),
          inView: AsymmetricVaultView,
        );
        expect(find.text('Hybrid Encrypt & Embed'), findsOneWidget);

        await _scrollTo(
          tester,
          find.descendant(
            of: find.byType(AsymmetricVaultView),
            matching: find.text('Extract & Verify'),
          ),
          inView: AsymmetricVaultView,
          delta: -220,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AsymmetricVaultView),
            matching: find.text('Extract & Verify'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Your Private Key (.pem)'), findsOneWidget);
        expect(find.text('Extract & Decrypt with Private Key'), findsOneWidget);

        // RSA Keys view
        await tester.tap(find.text('RSA Keys'));
        await tester.pumpAndSettle();
        expect(find.text('RSA-2048 Keypair Generator'), findsOneWidget);
        expect(find.text('Generate Keypair'), findsOneWidget);

        // Guide view
        await tester.tap(find.text('Guide'));
        await tester.pumpAndSettle();
        expect(find.text('100% Offline · Zero Network Permission'), findsOneWidget);
        expect(find.text('Desktop App Compatibility'), findsOneWidget);
        expect(find.textContaining('byte-for-byte', findRichText: true), findsNothing);
        await _scrollTo(
          tester,
          find.text('AVOID'),
          inView: LosslessGuideView,
        );
        expect(find.text('SAFE'), findsNWidgets(2));
        expect(find.text('AVOID'), findsOneWidget);
        await _scrollTo(
          tester,
          find.text('Sharing RSA Keys (.pem Files)'),
          inView: LosslessGuideView,
        );
        expect(find.text('Sharing RSA Keys (.pem Files)'), findsOneWidget);
        await _scrollTo(
          tester,
          find.text('Tamper Detection on Decode'),
          inView: LosslessGuideView,
        );
        expect(find.text('Tamper Detection on Decode'), findsOneWidget);
        await _scrollTo(
          tester,
          find.text('Non-Premultiplied PNG Handling'),
          inView: LosslessGuideView,
        );
        expect(find.text('Non-Premultiplied PNG Handling'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Mocked encode/verify/keygen flows render without overflow at 360x800',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final shareCalls = <Map<dynamic, dynamic>>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(engineChannel, (call) async {
      switch (call.method) {
        case 'shareFile':
          shareCalls.add(call.arguments as Map<dynamic, dynamic>);
          return true;
        case 'pickFile':
          final args = call.arguments as Map<dynamic, dynamic>;
          final role = args['role'] as String;
          if (role == 'private_key') {
            return {
              'path': '/tmp/alice_private.pem',
              'name': 'alice_private.pem',
              'sizeBytes': 1850,
              'encrypted': true,
            };
          }
          if (role == 'public_key') {
            return {
              'path': '/tmp/alice_public.pem',
              'name': 'alice_public.pem',
              'sizeBytes': 451,
              'encrypted': false,
            };
          }
          return {
            'path': '/tmp/cover.wav',
            'name': 'cover.wav',
            'sizeBytes': 176444,
            'mediaType': 'audio',
            'channels': 2,
            'sampleRate': 44100,
            'bitsPerSample': 16,
            'durationSeconds': 1.0,
            'totalSlots': 88200,
            'capacitySymBytes': 10900,
            'capacityAsymBytes': 10600,
          };
        case 'generatePassphrase':
          return 'Vault#Pass-9988-TestKey!';
        case 'symEncode':
          return {
            'outputPath': '/tmp/cover_stego.wav',
            'outputName': 'cover_stego.wav',
            'outputSizeBytes': 176444,
            'payloadBytes': 62,
            'elapsedMs': 41,
          };
        case 'symDecode':
          return {
            'message': 'Top secret payload verified.',
            'elapsedMs': 29,
          };
        case 'generateKeyPair':
          return {
            'publicPath': '/tmp/steganomail_public.pem',
            'publicName': 'steganomail_public.pem',
            'publicPem':
                '-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCg\n-----END PUBLIC KEY-----',
            'privatePath': '/tmp/steganomail_private.pem',
            'privateName': 'steganomail_private.pem',
            'privatePem':
                '-----BEGIN ENCRYPTED PRIVATE KEY-----\nMIIFLTBXBgkqhkiG9w0BBQ0wSjApBgkqhkiG9w\n-----END ENCRYPTED PRIVATE KEY-----',
            'encrypted': true,
          };
        default:
          return null;
      }
    });

    await tester.pumpWidget(const SteganomailApp());
    await tester.pumpAndSettle();

    // Symmetric WAV encode -> ResultCard -> Verify Output -> Decode
    await tester.tap(find.text('WAV Audio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select Cover'));
    await tester.pumpAndSettle();
    expect(find.text('cover.wav'), findsOneWidget);
    expect(find.text('READY'), findsOneWidget);

    await _scrollTo(
      tester,
      find.widgetWithText(TextField, 'Enter confidential text to encrypt & hide...'),
      inView: SymmetricVaultView,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter confidential text to encrypt & hide...'),
      'hello vault',
    );
    await tester.pumpAndSettle();
    expect(find.text('CAPACITY TELEMETRY'), findsOneWidget);

    await _scrollTo(
      tester,
      find.text('Gen Strong'),
      inView: SymmetricVaultView,
    );
    await tester.tap(find.text('Gen Strong'));
    await tester.pumpAndSettle();
    expect(find.text('Vault#Pass-9988-TestKey!'), findsOneWidget);

    await _scrollTo(
      tester,
      find.text('Encrypt & Scatter Embed'),
      inView: SymmetricVaultView,
    );
    await tester.tap(find.text('Encrypt & Scatter Embed'));
    await tester.pumpAndSettle();

    await _scrollTo(
      tester,
      find.text('Stego File Ready'),
      inView: SymmetricVaultView,
    );
    expect(find.text('Save As'), findsOneWidget);
    expect(find.text('Share File'), findsOneWidget);
    expect(find.text('Verify Output'), findsOneWidget);
    expect(find.text('Send SMTP'), findsNothing);

    // Pre-share lossless disclaimer dialog appears before invoking native share sheet
    final shareBtn = find.text('Share File');
    await tester.ensureVisible(shareBtn);
    await tester.pumpAndSettle();
    await tester.tap(shareBtn);
    await tester.pumpAndSettle();
    expect(find.text('Share Losslessly?'), findsOneWidget);
    expect(find.text('SAFE'), findsOneWidget);
    expect(find.text('AVOID'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(shareCalls, isEmpty);

    await tester.ensureVisible(shareBtn);
    await tester.pumpAndSettle();
    await tester.tap(shareBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Share'));
    await tester.pumpAndSettle();
    expect(shareCalls.length, 1);
    expect(shareCalls.first['path'], '/tmp/cover_stego.wav');

    final verifyBtn = find.text('Verify Output');
    await tester.ensureVisible(verifyBtn);
    await tester.pumpAndSettle();
    await tester.tap(verifyBtn);
    await tester.pumpAndSettle();

    await _scrollTo(
      tester,
      find.text('READY TO VERIFY'),
      inView: SymmetricVaultView,
      delta: -220,
    );
    expect(find.text('READY TO VERIFY'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'after verify switch');

    await _scrollTo(
      tester,
      find.text('Extract & Verify Tag'),
      inView: SymmetricVaultView,
    );
    await tester.tap(find.text('Extract & Verify Tag'));
    await tester.pumpAndSettle();

    await _scrollTo(
      tester,
      find.text('AES-GCM Tag Verified'),
      inView: SymmetricVaultView,
    );
    expect(find.text('Top secret payload verified.'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'after sym decode');

    // Asymmetric encrypted PKCS#8 key displays LOCKED + passphrase prompt
    await tester.tap(find.text('Asymmetric'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AsymmetricVaultView),
        matching: find.text('Extract & Verify'),
      ),
    );
    await tester.pumpAndSettle();
    await _scrollTo(
      tester,
      find.text('Load PEM'),
      inView: AsymmetricVaultView,
    );
    await tester.tap(find.text('Load PEM'));
    await tester.pumpAndSettle();
    expect(find.text('ENCRYPTED PKCS#8'), findsOneWidget);
    expect(find.text('LOCKED'), findsOneWidget);
    expect(find.text('Private Key Passphrase'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'after asym encrypted key');

    // RSA Key Manager generates keypair with PEM previews
    await tester.tap(find.text('RSA Keys'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Keypair'));
    await tester.pumpAndSettle();
    await _scrollTo(
      tester,
      find.text('steganomail_public.pem'),
      inView: KeyManagerView,
    );
    expect(find.text('steganomail_public.pem'), findsOneWidget);
    await _scrollTo(
      tester,
      find.text('steganomail_private.pem'),
      inView: KeyManagerView,
    );
    expect(find.text('steganomail_private.pem'), findsOneWidget);
    expect(find.text('PEM PREVIEW'), findsNWidgets(2));
    expect(find.text('Save PEM'), findsNWidgets(2));
    expect(
      find.descendant(of: find.byType(KeyPemOutputCard), matching: find.text('Share')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: find.byType(KeyPemOutputCard), matching: find.text('Copy')),
      findsNothing,
    );
    // PEM key share opens native share sheet directly without stego-media warning dialog
    final pemShareBtn = find
        .descendant(of: find.byType(KeyPemOutputCard), matching: find.text('Share'))
        .first;
    await tester.ensureVisible(pemShareBtn);
    await tester.pumpAndSettle();
    await tester.tap(pemShareBtn);
    await tester.pumpAndSettle();
    expect(find.text('Share Losslessly?'), findsNothing);
    expect(shareCalls.length, 2);
    expect(shareCalls.last['mimeType'], 'application/x-pem-file');
    expect(tester.takeException(), isNull, reason: 'after keygen');
  });
}
