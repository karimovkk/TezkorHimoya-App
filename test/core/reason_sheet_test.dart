import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';

import '../../test_preview/preview_harness.dart' show loadPreviewFonts;
import 'core_kit_harness.dart';

// Sabab oynasi (2026-11-20; Buyurtmalardagi bekor qilish oynasi — endi umumiy:
// advokatning rad etishi): tayyor sabablar kapsulalari, sababga qarab izoh
// maydoni (yo'q / ixtiyoriy / majburiy), 422 xatolari o'z joyida, so'rov
// paytida oyna yopilmaydi (sudrab ham), muvaffaqiyatda `true`.

List<ReasonChoice> _choices(String lang) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  return [
    ReasonChoice(value: 'busy', label: t('Bandman', 'Занят', 'Busy'), note: ReasonNote.none),
    ReasonChoice(value: 'not_my_specialization', label: t('Ixtisosligim emas', 'Не моя специализация', 'Not my field')),
    ReasonChoice(value: 'region_far', label: t('Hudud uzoq', 'Далёкий регион', 'Too far away')),
    ReasonChoice(value: 'time_mismatch', label: t('Vaqt mos emas', 'Время не подходит', 'Time does not fit')),
    ReasonChoice(
      value: 'conflict_of_interest',
      label: t("Manfaatlar to'qnashuvi", 'Конфликт интересов', 'Conflict of interest'),
    ),
    ReasonChoice(value: 'sick_or_vacation', label: t("Kasallik / ta'til", 'Болезнь / отпуск', 'Illness / leave')),
    ReasonChoice(value: 'other', label: t('Boshqa', 'Другое', 'Other'), note: ReasonNote.required),
  ];
}

/// Oynani ochadigan tugma; natija [onResult] ga.
Widget _opener({
  required Future<void> Function(String choice, String text) submit,
  String lang = 'uz',
  String? title,
  bool choices = true,
  bool enableDrag = false,
  bool generalWithField = true,
  int minLength = 0,
  Map<String, String>? errorCodes,
  bool Function(Object error)? onError,
  void Function(bool? result)? onResult,
}) {
  String t(String uz, String ru, String en) => kitText(lang, uz: uz, ru: ru, en: en);
  return Builder(
    builder: (context) => TextButton(
      onPressed: () async {
        final r = await showReasonSheet(
          context,
          icon: AppIcons.duoHandshake,
          title: title ?? t('Nega rad etasiz?', 'Причина отказа', 'Why do you decline?'),
          lead: t(
            "Sabab mijozga ko'rsatilmaydi — faqat tahlil uchun.",
            'Причина не видна клиенту — только для анализа.',
            'The client does not see the reason — it is for analysis only.',
          ),
          choices: choices ? _choices(lang) : const [],
          initialChoice: 'busy',
          label: t('Izoh', 'Комментарий', 'Note'),
          requiredLabel: t('Izoh (majburiy)', 'Комментарий (обязательно)', 'Note (required)'),
          helper: choices ? null : t('Ixtiyoriy', 'Необязательно', 'Optional'),
          requiredText: t('Sababni yozing', 'Напишите причину', 'Write the reason'),
          tooShortText: t('Kamida 10 ta belgi', 'Не менее 10 символов', 'At least 10 characters'),
          minLength: minLength,
          confirmLabel: t('Rad etish', 'Отказаться', 'Decline'),
          busyLabel: t('Yuborilmoqda…', 'Отправляем…', 'Sending…'),
          keepLabel: t('Orqaga', 'Назад', 'Back'),
          enableDrag: enableDrag,
          generalWithField: generalWithField,
          textErrorKeys: const ['note', 'reason_text', 'reason'],
          errorCodes: errorCodes,
          submit: submit,
          onError: onError,
        );
        onResult?.call(r);
      },
      child: const Text('open'),
    ),
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder _pill(String label) => find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('without choices: only the text field (as in client orders); too short, then sent → true', (
    tester,
  ) async {
    final sent = <(String, String)>[];
    bool? result;
    await pumpKit(
      tester,
      _opener(choices: false, minLength: 10, submit: (c, t) async => sent.add((c, t)), onResult: (r) => result = r),
    );
    await _open(tester);
    expect(find.byType(AppTextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'qisqa');
    await tester.tap(find.text('Rad etish'));
    await tester.pump();
    expect(find.text('Kamida 10 ta belgi'), findsOneWidget);
    expect(sent, isEmpty);
    await tester.enterText(find.byType(TextField), '  Boshqa mutaxassis topildi  ');
    await tester.tap(find.text('Rad etish'));
    await tester.pumpAndSettle();
    expect(sent, [('', 'Boshqa mutaxassis topildi')]);
    expect(result, isTrue);
    expect(find.byType(ActionSheet), findsNothing);
    await closeKit(tester);
  });

  testWidgets('choices: the initial one is selected; the note follows the choice (none / optional / required)', (
    tester,
  ) async {
    final sent = <(String, String)>[];
    await pumpKit(tester, _opener(submit: (c, t) async => sent.add((c, t))));
    await _open(tester);
    final cs = Theme.of(tester.element(find.byType(ActionSheet))).colorScheme;
    expect(find.byType(ChoicePills<String>), findsOneWidget, reason: 'the one in-sheet choice style');
    expect(tester.widget<Text>(find.text('Bandman')).style?.color, cs.primary, reason: 'selected');
    expect(find.byIcon(AppIcons.check), findsOneWidget);
    expect(find.byType(AppTextField), findsNothing, reason: '"Busy" needs no note');

    await tester.tap(_pill('Vaqt mos emas'));
    await tester.pumpAndSettle();
    expect(find.byType(AppTextField), findsOneWidget);
    expect(find.text('Izoh'), findsOneWidget);

    await tester.tap(_pill('Boshqa'));
    await tester.pumpAndSettle();
    expect(find.text('Izoh (majburiy)'), findsOneWidget);
    await tester.tap(find.text('Rad etish'));
    await tester.pump();
    expect(find.text('Sababni yozing'), findsOneWidget);
    expect(sent, isEmpty);

    await tester.enterText(find.byType(TextField), 'Mijoz bilan avval ishlaganman');
    await tester.tap(find.text('Rad etish'));
    await tester.pumpAndSettle();
    expect(sent, [('other', 'Mijoz bilan avval ishlaganman')]);
    await closeKit(tester);

    // Izohsiz sabab: matn yuborilmaydi.
    sent.clear();
    await pumpKit(tester, _opener(submit: (c, t) async => sent.add((c, t))));
    await _open(tester);
    await tester.tap(find.text('Rad etish'));
    await tester.pumpAndSettle();
    expect(sent, [('busy', '')]);
    await closeKit(tester);
  });

  testWidgets('422: errors under the capsules and the field; the general text is not repeated when asked', (
    tester,
  ) async {
    await pumpKit(
      tester,
      _opener(
        generalWithField: false,
        submit: (c, t) async =>
            throw ApiError(422, fieldErrors: {'reason_code': "Sabab noto'g'ri", 'note': 'Izoh juda qisqa'}),
      ),
    );
    await _open(tester);
    await tester.tap(_pill('Vaqt mos emas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('Rad etish'));
    await tester.pumpAndSettle();
    expect(find.text("Sabab noto'g'ri"), findsOneWidget);
    expect(find.text('Izoh juda qisqa'), findsOneWidget);
    expect(tester.widget<ActionSheet>(find.byType(ActionSheet)).error, isEmpty);
    await closeKit(tester);

    // Ekranning o'z kodi — umumiy matn.
    await pumpKit(
      tester,
      _opener(
        errorCodes: const {'order_taken': 'Buyurtmani boshqa advokat oldi'},
        submit: (c, t) async => throw ApiError(409, code: 'order_taken'),
      ),
    );
    await _open(tester);
    await tester.tap(find.text('Rad etish'));
    await tester.pumpAndSettle();
    expect(find.text('Buyurtmani boshqa advokat oldi'), findsOneWidget);
    expect(find.byType(ActionSheet), findsOneWidget, reason: 'stays open on error');
    await closeKit(tester);
  });

  testWidgets('onError handles it → the sheet closes with false', (tester) async {
    bool? result;
    await pumpKit(
      tester,
      _opener(submit: (c, t) async => throw ApiError(403), onError: (_) => true, onResult: (r) => result = r),
    );
    await _open(tester);
    await tester.tap(find.text('Rad etish'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(find.byType(ActionSheet), findsNothing);
    await closeKit(tester);
  });

  testWidgets('while sending: busy label, choices locked, no closing by back, barrier or drag', (tester) async {
    final gate = Completer<void>();
    await pumpKit(tester, _opener(enableDrag: true, submit: (c, t) => gate.future));
    await _open(tester);
    await tester.tap(find.text('Rad etish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Yuborilmoqda…'), findsOneWidget);
    // Kapsulalar qulf.
    await tester.tap(_pill('Hudud uzoq'), warnIfMissed: false);
    await tester.pump();
    final cs = Theme.of(tester.element(find.byType(ActionSheet))).colorScheme;
    expect(tester.widget<Text>(find.text('Bandman')).style?.color, cs.primary);
    // "Orqaga" (tizim), fon va sudrash yopmaydi.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.drag(find.text('Nega rad etasiz?'), const Offset(0, 500));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ActionSheet), findsOneWidget);
    // Tutqichdan boshlangan sudrash ham ushlanadi (2026-11-23: ilgari tutqich chetda qolardi).
    await tester.dragFrom(tester.getCenter(find.byKey(const ValueKey('sheet-handle'))), const Offset(0, 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ActionSheet), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing, reason: 'closed after success');
    await closeKit(tester);

    // So'rov yo'q paytda — sudrab yopiladi.
    await pumpKit(tester, _opener(enableDrag: true, submit: (c, t) async {}));
    await _open(tester);
    await tester.drag(find.text('Nega rad etasiz?'), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.byType(ActionSheet), findsNothing);
    await closeKit(tester);
  });

  testWidgets('tap targets are at least 48 pt', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpKit(tester, _opener(submit: (c, t) async {}));
    await _open(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
    await closeKit(tester);
  });

  testWidgets('320–430 pt × uz/uz_Cyrl/ru/en × text ×1/1.3/2: nothing is cut, no word splits, no overflow', (
    tester,
  ) async {
    for (final lang in kitLangs) {
      // Haqiqiy ARB sarlavhalari (advokatning rad etishi, chiqish va boshlash oynalari).
      final l = kitL10n(lang);
      final titles = [l.sellerKitDeclineTitle, l.commonDiscardTitle, l.sellerWorkStartConfirmTitle];
      for (final width in kitWidths) {
        for (final (i, scale) in kitScales.indexed) {
          await pumpKit(
            tester,
            _opener(lang: lang, title: titles[i % titles.length], submit: (c, t) async {}),
            width: width,
            lang: lang,
            scale: scale,
          );
          await _open(tester);
          // Majburiy izohli sabab: maydon ham ko'rinsin.
          await tester.ensureVisible(_pill(_choices(lang).last.label));
          await tester.pumpAndSettle();
          await tester.tap(_pill(_choices(lang).last.label));
          await tester.pumpAndSettle();
          expectWhole(tester, '$lang $width ×$scale');
          await closeKit(tester);
        }
      }
    }
  });
}
