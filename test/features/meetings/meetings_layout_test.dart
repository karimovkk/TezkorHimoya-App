import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/call_history_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_join_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meeting_new_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/meetings_screen.dart';
import 'package:tezkor_himoya_app/features/meetings/ui/widgets/meeting_people_sheet.dart';

import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'meetings_fakes.dart';

/// Joylashuv (haqiqiy shriftlar): 320/375/393/430 pt × uz/uz_Cyrl/ru/en ×
/// matn ×1/×1,3/×2, yorug' va qorong'i — hech narsa kesilmaydi ("…" yo'q,
/// so'z bo'linmaydi), toshmaydi, tugmalar ≥ 48 pt.

/// Uzun nomlar va hamma holatlar bitta ro'yxatda.
FakeMeetingsRepository _repo() => FakeMeetingsRepository(
  items: [
    meeting(
      'a',
      status: 'invited',
      caller: 'u-op',
      callerName: 'Muhammadali Abdurahmonov',
      title: 'Mehnat nizosi bo\'yicha dastlabki maslahat va hujjatlarni ko\'rib chiqish',
      people: 12,
    ),
    meeting('l', status: 'left', caller: 'u-op', title: 'Sud majlisiga tayyorgarlik'),
    meeting(
      's',
      callStatus: 'scheduled',
      caller: 'u-op',
      status: 'invited',
      startedAt: meetingsNow.add(const Duration(minutes: 40)),
    ),
    meeting(
      'c',
      callStatus: 'scheduled',
      status: 'invited',
      caller: 'u-op',
      startedAt: meetingsNow,
      canStartNow: false,
    ),
    meeting('p', callStatus: 'ended', duration: 3754, endedAt: meetingsNow.subtract(const Duration(hours: 3))),
    meeting('x', callStatus: 'expired', status: 'invited', caller: 'u-op', title: ''),
    meeting('m', callStatus: 'ended', status: 'invited', caller: 'u-op', callerName: 'Aleksandra Kuznetsova-Rahimova'),
    meeting('d', callStatus: 'ended', status: 'declined', caller: 'u-op'),
  ],
);

const _people = [
  InviteCandidate(
    id: 'u-1',
    name: 'Aleksandra Kuznetsova-Rahimova',
    maskedPhone: '+998 90 *** ** 67',
    role: InviteRole.client,
  ),
  InviteCandidate(id: 'u-2', name: 'Muhammadali Abdurahmonov', role: InviteRole.advokat, publicId: 'TH-48213'),
];

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  required double scale,
  required bool dark,
  double height = 900,
}) async {
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        ...meetingsOverrides(repo: _repo()),
        inviteSearchProvider.overrideWith((ref) => FakeInviteSearch(_people)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Ko'rinib turgan tugmalar ≥ 48 pt.
void _expectTargets(WidgetTester tester, String where) {
  for (final type in [WideButton, IconButton, InlineAction]) {
    for (final e in find.byType(type).evaluate()) {
      final box = e.renderObject;
      if (box is! RenderBox || !box.hasSize) continue;
      expect(box.size.height, greaterThanOrEqualTo(48), reason: '$where: $type');
      expect(box.size.width, greaterThanOrEqualTo(48), reason: '$where: $type');
    }
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in const [320.0, 375.0, 393.0, 430.0]) {
    for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        testWidgets('meetings: ${width.toInt()} pt, $lang, text ×$scale', (tester) async {
          for (final dark in const [false, true]) {
            final tag = '${dark ? 'dark' : 'light'} $lang ${width.toInt()} ×$scale';
            await _pump(tester, const MeetingsScreen(), width: width, lang: lang, scale: scale, dark: dark);
            _expectWhole(tester, 'list $tag');
            _expectTargets(tester, 'list $tag');
            // Har filtr.
            for (final i in const [1, 2]) {
              final pills = find
                  .byType(InkWell)
                  .evaluate()
                  .where((e) => e.widget is InkWell && (e.widget as InkWell).customBorder is StadiumBorder);
              if (pills.length <= i) break;
              await tester.tap(find.byWidget(pills.elementAt(i).widget));
              await _settle(tester);
              _expectWhole(tester, 'filter $i $tag');
            }

            await _pump(tester, const MeetingNewScreen(), width: width, lang: lang, scale: scale, dark: dark);
            await tester.ensureVisible(find.byKey(const ValueKey('meeting-add-people')));
            await _settle(tester);
            await tester.tap(find.byKey(const ValueKey('meeting-add-people')));
            await _settle(tester);
            await tester.enterText(find.byType(TextField).last, 'a');
            await tester.pump(const Duration(milliseconds: 350));
            await _settle(tester);
            _expectWhole(tester, 'people sheet $tag');
            for (final p in _people) {
              final row = find.descendant(of: find.byType(MeetingPeopleSheet), matching: find.text(p.name));
              if (row.evaluate().isEmpty) continue;
              await tester.tap(row.first, warnIfMissed: false);
              await tester.pump();
            }
            final done = find.descendant(of: find.byType(MeetingPeopleSheet), matching: find.byType(WideButton));
            await tester.ensureVisible(done);
            await tester.tap(done, warnIfMissed: false);
            await _settle(tester);
            _expectWhole(tester, 'new $tag');
            _expectTargets(tester, 'new $tag');

            await _pump(tester, const CallHistoryScreen(), width: width, lang: lang, scale: scale, dark: dark);
            _expectWhole(tester, 'history $tag');
            _expectTargets(tester, 'history $tag');

            await _pump(
              tester,
              const MeetingJoinScreen(roomId: 'room-p', callId: 'call-p'),
              width: width,
              lang: lang,
              scale: scale,
              dark: dark,
            );
            _expectWhole(tester, 'join ended $tag');
            _expectTargets(tester, 'join ended $tag');
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
