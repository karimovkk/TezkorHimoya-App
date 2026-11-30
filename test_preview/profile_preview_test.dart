// Profil va sozlamalar ko'rinishi: flutter test test_preview/profile_preview_test.dart
// → build/previews/profile_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_events_screen.dart';
import 'package:tezkor_himoya_app/features/support/logic/feedback_form.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_feedback_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_screen.dart';
import 'package:tezkor_himoya_app/features/support/ui/support_ticket_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/edit_profile_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/language_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/otp_channel_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/profile_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/reviews_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/security_screen.dart';
import 'package:tezkor_himoya_app/features/profile/ui/sessions_screen.dart';

import 'fakes/app_lock_fakes.dart' show appLockTestOverrides;
import 'fakes/base_fakes.dart';
import 'fakes/profile_fakes.dart';
import 'fakes/support_fakes.dart';
import 'preview_harness.dart';

/// Kirgan mijoz (umumiy sessiya bilan bir xil) + "Mening ID".
class _Session extends SessionController {
  _Session([this.extra = const {}]);

  final Map<String, dynamic> extra;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({
      'id': 'u-client',
      'lexgo_id': 'TH-100245',
      'role': 'client',
      'name': 'Aziz Karimov',
      'phone': '+998901234567',
      'two_factor_enabled': false,
      ...extra,
    }),
  );
}

Future<List<Override>> _overrides({Map<String, dynamic> user = const {}, UserSocket? socket}) async {
  // test_preview/ — test papkasi emas, lekin bu ham test.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  return [
    sessionProvider.overrideWith(() => _Session(user)),
    badgesProvider.overrideWith(PreviewBadges.new),
    userSocketProvider.overrideWithValue(socket ?? PreviewUserSocket()),
    prefsProvider.overrideWithValue(prefs),
    ...profilePreviewOverrides(),
    // Ilova qulfi — soxta (qulf o'rnatilmagan).
    ...appLockTestOverrides(),
  ];
}

/// Ekrandagi holatni (masalan, ochilgan oyna) qayta rasmga oladi.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });

  testWidgets('profile tab', (tester) async {
    final o = await _overrides();
    await savePreview(tester, 'profile_tab_full', const ProfileScreen(), overrides: o, size: const Size(393, 2050));
    await savePreview(tester, 'profile_tab', const ProfileScreen(), overrides: o);
    await savePreview(
      tester,
      'profile_tab_dark',
      const ProfileScreen(),
      overrides: o,
      dark: true,
      size: const Size(393, 1300),
    );
    await savePreview(tester, 'profile_tab_ru', const ProfileScreen(), overrides: o, lang: 'ru');
  });

  testWidgets('edit profile', (tester) async {
    await savePreview(tester, 'profile_edit', const EditProfileScreen(), overrides: await _overrides());
  });

  testWidgets('dark: security', (tester) async {
    await savePreview(
      tester,
      'profile_security_dark',
      const SecurityScreen(),
      overrides: await _overrides(),
      dark: true,
    );
  });

  testWidgets('reviews', (tester) async {
    await savePreview(tester, 'profile_reviews', const ReviewsScreen(), overrides: await _overrides());
    await tester.tap(find.text('Baholash'));
    await _capture(tester, 'profile_reviews_rate');
  });

  testWidgets('security (2FA)', (tester) async {
    await savePreview(tester, 'profile_security', const SecurityScreen(), overrides: await _overrides());
    await tester.tap(find.text('Bir martalik kod'));
    await _capture(tester, 'profile_security_code');
    // Yangi ProviderScope (holat qayta boshlanadi).
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, 'profile_security_totp_start', const SecurityScreen(), overrides: await _overrides());
    await tester.tap(find.text('Authenticator ilova'));
    await _capture(tester, 'profile_security_totp');
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'profile_security_on',
      const SecurityScreen(),
      overrides: await _overrides(user: const {'two_factor_enabled': true, 'two_factor_method': 'totp'}),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'profile_security_mandatory',
      const SecurityScreen(),
      overrides: await _overrides(
        user: const {'role': 'advokat', 'two_factor_enabled': true, 'two_factor_method': 'telegram'},
      ),
    );
    // Davriy taymerli vidjetlar testdan keyin qolmasin.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sessions', (tester) async {
    await savePreview(tester, 'profile_sessions', const SessionsScreen(), overrides: await _overrides());
  });

  testWidgets('language and theme', (tester) async {
    final o = await _overrides();
    await savePreview(tester, 'profile_language', const LanguageScreen(), overrides: o);
    await savePreview(tester, 'profile_language_dark', const LanguageScreen(), overrides: o, dark: true);
  });

  testWidgets('otp channel', (tester) async {
    await savePreview(tester, 'profile_otp_channel', const OtpChannelScreen(), overrides: await _overrides());
    await tester.tap(find.text('SMS'));
    await _capture(tester, 'profile_otp_channel_pick');
    await tester.tap(find.text('Tasdiqlash kodini yuborish'));
    await _capture(tester, 'profile_otp_channel_code');
    await tester.pumpWidget(const SizedBox());
  });

  // ── Xavfsizlik jurnali (2026-11-23, w3-account) ───────────────────────

  testWidgets('security: page and security events', (tester) async {
    await savePreview(
      tester,
      'profile_security_logs',
      const SecurityScreen(),
      overrides: await _overrides(),
      size: const Size(393, 1500),
    );
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, 'profile_security_events', const SecurityEventsScreen(), overrides: await _overrides());
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'profile_security_events_dark_ru',
      const SecurityEventsScreen(),
      overrides: await _overrides(),
      dark: true,
      lang: 'ru',
    );
    await tester.pumpWidget(const SizedBox());
  });

  // ── Yordam (support_preview_test boshqa paketda band edi — shu yerda) ──

  testWidgets('support: hub with hours, call and search; feedback; operator call card', (tester) async {
    Future<List<Override>> withSupport({String role = 'client', UserSocket? socket, bool feedback = false}) async => [
      ...await _overrides(user: {'role': role}, socket: socket),
      ...supportPreviewOverrides(feedback: feedback),
    ];
    await savePreview(tester, 'support_hub_contact', const SupportScreen(), overrides: await withSupport());
    await tester.enterText(find.byType(TextField), 'hujjat');
    await _capture(tester, 'support_hub_search');
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'support_hub_contact_dark_ru',
      const SupportScreen(),
      overrides: await withSupport(),
      dark: true,
      lang: 'ru',
    );
    await tester.pumpWidget(const SizedBox());

    await savePreview(
      tester,
      'support_feedback',
      SupportFeedbackScreen(pickShot: () async => const FeedbackShotPreview().shot),
      overrides: await withSupport(role: 'advokat', feedback: true),
      size: const Size(393, 2600),
    );
    await tester.tap(find.text('Yuborish'));
    await _capture(tester, 'support_feedback_errors');
    await tester.pumpWidget(const SizedBox());
    await savePreview(
      tester,
      'support_feedback_dark_uz_cyrl_320',
      const SupportFeedbackScreen(),
      overrides: await withSupport(role: 'yurist', feedback: true),
      dark: true,
      lang: 'uz_Cyrl',
      textScale: 1.3,
      size: const Size(320, 3600),
    );
    await tester.pumpWidget(const SizedBox());

    final socket = _RingSocket();
    await savePreview(
      tester,
      'support_ring',
      const SupportTicketScreen(ticketId: 't-101'),
      overrides: await withSupport(socket: socket),
    );
    socket.ring('t-101');
    await _capture(tester, 'support_ring_card');
    await tester.pumpWidget(const SizedBox());
  });
}

/// Ko'rinish uchun skrinshot (kichik ko'k kvadrat JPEG emas — data URL ko'rinishi uchun yetarli).
class FeedbackShotPreview {
  const FeedbackShotPreview();

  FeedbackShot get shot =>
      const FeedbackShot(name: 'Screenshot_2026-11-23_09-41.png', dataUrl: 'data:image/png;base64,');
}

/// Operator qo'ng'irog'i hodisasini yuboradigan socket (ko'rinish uchun).
class _RingSocket extends PreviewUserSocket {
  final _frames = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => _frames.stream;

  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();

  void ring(String ticketId) => _frames.add({
    'event': 'support.call_created',
    'ticket_id': ticketId,
    'message': {
      'call_id': 'call-1',
      'room_id': 'room-1',
      'call': {'id': 'call-1', 'call_type': 'video', 'status': 'ringing'},
    },
  });
}
