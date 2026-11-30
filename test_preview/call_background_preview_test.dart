import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/platform/call_background.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background.dart';
import 'package:tezkor_himoya_app/features/calls/logic/background/call_background_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_background_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/modules/call_more_sheet.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';

import '../test/features/calls/background/call_background_test.dart' show FakeBackgroundChannel;
import '../test/features/calls/modules/module_fakes.dart';
import 'preview_harness.dart';

/// "Fon effektlari" oynasi. Kamera o'rnida — native yadroning haqiqiy natijalari
/// (`tool/call_background/run.sh` → `build/call_background/call_bg_*.png`; bo'lmasa — kulrang).
/// `flutter test test_preview/call_background_preview_test.dart` → `build/previews/call_background_*.png`.
class _Track implements lk.VideoTrack {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String _frameOf(CallBackground b) => switch (b.kind) {
  CallBackgroundKind.none => 'input',
  CallBackgroundKind.blurLight => 'blur_light',
  CallBackgroundKind.blur => 'blur',
  CallBackgroundKind.backdrop => 'bg_${b.backdrop!.name}',
};

final _frames = <String, Uint8List>{};

Widget _camera() => Consumer(
  builder: (context, ref, _) {
    final file = File('build/call_background/call_bg_${_frameOf(ref.watch(callBackgroundProvider).selected)}.png');
    if (!file.existsSync()) return const ColoredBox(color: Color(0xFF556677));
    final bytes = _frames.putIfAbsent(file.path, file.readAsBytesSync);
    return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
  },
);

void main() {
  setUpAll(loadPreviewFonts);
  final session = moduleSession();

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget sheet, {
    String? saved,
    String lang = 'uz',
    Size size = const Size(393, 852),
    double textScale = 1,
  }) async {
    // test_preview/ — test papkasi emas, lekin bu ham test.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    // SharedPreferences nusxasi keshlanadi — tanlov har rasm oldidan yoziladi; eski ProviderScope yopiladi
    // (aks holda effekt holati oldingi rasmdan qoladi).
    await prefs.setCallBackground(saved);
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      name,
      Scaffold(
        backgroundColor: AppColors.callShade,
        body: CallVideoScope(
          builder: (_, _) => _camera(),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Theme(data: AppTheme.dark(), child: sheet),
          ),
        ),
      ),
      overrides: [
        ...moduleOverrides(
          api: FakeCallApi(),
          data: FakeDataChannel(),
          call: CallViewState(phase: CallPhase.live, micOn: true, camOn: true, localVideo: _Track()),
        ),
        prefsProvider.overrideWithValue(prefs),
        callBackgroundChannelProvider.overrideWithValue(FakeBackgroundChannel()),
      ],
      lang: lang,
      size: size,
      textScale: textScale,
    );
  }

  testWidgets('call background sheet', (tester) async {
    await shot(tester, 'call_background_none', CallBackgroundSheet(session: session));
    await shot(tester, 'call_background_blur', CallBackgroundSheet(session: session), saved: 'blur');
    await shot(tester, 'call_background_office', CallBackgroundSheet(session: session), saved: 'bg:office');
    await shot(tester, 'call_background_warm', CallBackgroundSheet(session: session), saved: 'bg:warm');
    await shot(
      tester,
      'call_background_brand_ru',
      CallBackgroundSheet(session: session),
      saved: 'bg:brand',
      lang: 'ru',
    );
    await shot(
      tester,
      'call_background_320',
      CallBackgroundSheet(session: session),
      saved: 'blur_light',
      size: const Size(320, 568),
      textScale: 1.3,
    );
    await shot(tester, 'call_background_more', CallMoreSheet(session: session, effects: true), saved: 'bg:office');
  });
}
