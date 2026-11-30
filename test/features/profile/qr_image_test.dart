import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/profile/data/models/totp_setup.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_api.dart';
import 'package:tezkor_himoya_app/features/profile/data/profile_repository.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/qr_image.dart';

import 'fake_api.dart';

const _svg =
    '<?xml version="1.0"?><svg xmlns="http://www.w3.org/2000/svg" width="21" height="21">'
    '<rect width="7" height="7"/></svg>';

void main() {
  late FakeApi api;

  Future<void> pump(WidgetTester tester, String source, {Widget? caption}) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [profileRepositoryProvider.overrideWithValue(ProfileRepository(ProfileApi(api)))],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: QrImage(source: source, fallback: const Text('no-qr'), caption: caption),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  setUp(() {
    api = FakeApi(
      (_, _, _) => null,
      files: {
        '/auth/2fa/totp/qr': DownloadedFile(bytes: utf8.encode(_svg), fileName: 'qr.svg', contentType: 'image/svg+xml'),
        '/auth/2fa/totp/qr.txt': const DownloadedFile(bytes: [1, 2, 3], fileName: '', contentType: 'text/plain'),
      },
    );
  });

  testWidgets('SVG markup from TOTP setup (web qrSrc data URL) is drawn as SVG', (tester) async {
    await pump(tester, TotpSetup.qrSource(_svg));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('no-qr'), findsNothing);
  });

  testWidgets('base64 SVG data URL is drawn as SVG', (tester) async {
    await pump(tester, 'data:image/svg+xml;base64,${base64Encode(utf8.encode(_svg))}');
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('PNG data URL is drawn as a bitmap', (tester) async {
    await pump(tester, 'data:image/png;base64,${base64Encode(img.encodePng(img.Image(width: 4, height: 4)))}');
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
  });

  testWidgets('backend-relative path is loaded with Bearer; SVG bytes are drawn as SVG', (tester) async {
    await pump(tester, '/auth/2fa/totp/qr');
    expect(api.calls.single.path, '/auth/2fa/totp/qr');
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('the caption shows only once the QR is drawn (web hides the hint with a broken QR)', (tester) async {
    Future<void> settleDecode() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump();
    }

    final png = base64Encode(img.encodePng(img.Image(width: 4, height: 4)));
    await pump(tester, 'data:image/png;base64,$png', caption: const Text('hint'));
    await settleDecode();
    expect(find.text('hint'), findsOneWidget);

    await pump(tester, 'data:image/png;base64,${base64Encode(utf8.encode('broken'))}', caption: const Text('hint'));
    await settleDecode();
    expect(find.text('hint'), findsNothing);
    expect(find.text('no-qr'), findsOneWidget);
  });

  testWidgets('a non-image answer, an http:// URL or a bare string shows the fallback', (tester) async {
    await pump(tester, '/auth/2fa/totp/qr.txt');
    expect(find.text('no-qr'), findsOneWidget);
    await pump(tester, 'http://insecure.example/qr.png');
    expect(find.text('no-qr'), findsOneWidget);
    await pump(tester, 'qr.png');
    expect(find.text('no-qr'), findsOneWidget);
  });
}
