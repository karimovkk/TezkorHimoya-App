// Backend tuzatishlari (2026-11-23, BACKEND FIXES LIVE) — o'zgargan ko'rinishlar:
//   flutter test test_preview/backend_fixes_preview_test.dart
//   → build/previews/bf_*.png
//
// - Tezkor advokat: express qo'ng'iroq ulanmay so'rov navbatga qaytdi ("Advokat
//   javob bermadi" / mijoz o'zi yopgan — "Qo'ng'iroq bekor qilindi");
// - SOS: sarlavhadagi "Murojaatlarim" tugmasi va ro'yxat oynasi;
// - parolni tiklash: kod 2-qadamda tekshiriladi, noto'g'ri kod shu qadamda qoladi.
// Ma'lumot — xotiradagi soxta backend (tarmoq yo'q).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/otp_field.dart';
import 'package:tezkor_himoya_app/features/auth/data/auth_repository.dart';
import 'package:tezkor_himoya_app/features/auth/ui/forgot_password_screen.dart';
import 'package:tezkor_himoya_app/features/sos/ui/sos_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';

import '../test/features/auth/auth_fakes.dart';
import '../test/features/urgent/urgent_request_fixtures.dart';
import 'fakes/sos_fakes.dart';
import 'preview_harness.dart';

const _unanswered = 'u-unanswered';
const _hungUp = 'u-hung-up';

/// Express YTH so'rovi: navbatchi advokatga biriktirilgan, qo'ng'iroq ulanmadi,
/// so'rov navbatga qaytdi ([by] — o'tishni kim qildi; mijoz bo'lsa "bekor qilindi").
Map<String, dynamic> _backToPool(String id, {String by = ''}) {
  String at(Duration d) => urgentPageNow.add(d).toIso8601String();
  return {
    'id': id,
    'work_id': 'LGT-20261123-5E1A90C2',
    'service_kind': 'traffic_accident_consultation',
    'status': 'open_pool',
    'client': {'id': 'u-client', 'name': 'Aziz Karimov'},
    'lifecycle': {
      'next_statuses': ['claimed', 'cancelled'],
      'final_statuses': ['completed', 'cancelled', 'expired'],
    },
    'created_at': at(const Duration(minutes: -9)),
    'payload': {
      'need': "Chorrahada yengil to'qnashuv bo'ldi. Ikkinchi haydovchi aybni tan olmayapti.",
      'assignment_mode': 'direct_on_duty_call',
      'immediate_call': true,
      'meeting_minutes': 30,
      'status_history': [
        {'from': '', 'to': 'claimed', 'changed_at': at(const Duration(minutes: -9))},
        {'from': 'claimed', 'to': 'open_pool', 'changed_by_user_id': by, 'changed_at': at(const Duration(minutes: -2))},
      ],
    },
  };
}

void _urgent(String name, String id, {String lang = 'uz', Size size = const Size(393, 852), double textScale = 1}) {
  testWidgets(name, (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = () => urgentPageNow;
    // ignore: invalid_use_of_visible_for_testing_member
    addTearDown(() => UrgentCaseCard.debugClock = null);
    final router = urgentPageRouter(id);
    addTearDown(router.dispose);
    final rows = [...urgentPageRows(), _backToPool(_unanswered), _backToPool(_hungUp, by: 'u-client')];
    await savePreview(
      tester,
      name,
      const SizedBox(),
      router: router,
      overrides: urgentPageOverrides(FakeUrgentBackend(rows)),
      size: size,
      lang: lang,
      textScale: textScale,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

void _sos(
  String name, {
  String lang = 'uz',
  Size size = const Size(393, 852),
  double textScale = 1,
  bool dark = false,
}) {
  testWidgets(name, (tester) async {
    await savePreview(
      tester,
      '${name}_page',
      const SosScreen(),
      overrides: sosPreviewOverrides(previewSosHistory),
      lang: lang,
      size: size,
      textScale: textScale,
      dark: dark,
    );
    await tester.tap(find.widgetWithIcon(IconButton, AppIcons.history));
    await captureCurrent(tester, name);
  });
}

void _forgot(String name, {String lang = 'uz', Size size = const Size(393, 852), double textScale = 1}) {
  testWidgets(name, (tester) async {
    final repo = FakeAuthRepository()
      ..forgots.add(challenge('r1'))
      ..codeChecks.add(ApiError.fromResponse(400, {'detail': "Kod noto'g'ri"}));
    await savePreview(
      tester,
      '${name}_phone',
      const ForgotPasswordScreen(),
      overrides: [authRepositoryProvider.overrideWithValue(repo), sessionProvider.overrideWith(FakeSession.new)],
      lang: lang,
      size: size,
      textScale: textScale,
    );
    final l = await AppLocalizations.delegate.load(previewLocale(lang));
    await tester.enterText(find.byType(TextFormField).first, '901234567');
    await tester.tap(find.text(l.commonContinue));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.enterText(find.descendant(of: find.byType(OtpField), matching: find.byType(EditableText)), '111111');
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await captureCurrent(tester, name);
  });
}

void main() {
  setUpAll(loadPreviewFonts);

  _urgent('bf_urgent_unanswered', _unanswered);
  _urgent('bf_urgent_call_cancelled', _hungUp);
  _urgent('bf_urgent_unanswered_320_ru_x13', _unanswered, lang: 'ru', size: const Size(320, 640), textScale: 1.3);
  _urgent('bf_urgent_unanswered_uz_Cyrl_x2', _unanswered, lang: 'uz_Cyrl', textScale: 2);

  _sos('bf_sos_history');
  _sos('bf_sos_history_dark', dark: true);
  _sos('bf_sos_history_320_ru_x13', lang: 'ru', size: const Size(320, 640), textScale: 1.3);
  _sos('bf_sos_history_en_x2', lang: 'en', textScale: 2);

  _forgot('bf_forgot_code_wrong');
  _forgot('bf_forgot_code_wrong_320_ru', lang: 'ru', size: const Size(320, 640));
}
