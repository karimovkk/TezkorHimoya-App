// Core kit ko'rinishi (2026-11-20, advokat va yurist rolining umumiy bo'laklari):
//   flutter test test_preview/core_kit_preview_test.dart → build/previews/core_kit_*.png
//
// (2026-11-21: ko'k bosh panel, raqamli shisha plitkalar va kun tartibi — egasi rad etgan,
// kod va ko'rinishlari olib tashlangan.)
// - core_kit_steps.png — tik qadamlar: tasdiq yo'li, halqali hozirgi qadam, bekor qilingan.
// - core_kit_filters.png — kapsulalar: oddiy (16), ixcham (12/9) va o'ralgan; 320 pt ×2.
// - core_kit_quote_actions.png — iqtibos (yopiq / ochiq) va och amallar.
// - core_kit_countdown.png — sanoqlar: ko'k, 5 daqiqadan kam (qizil), muddat o'tgan, mijozniki.
// - sheets_core_kit_reason[_other].png — rad etish sabablari (ChoicePills), "Boshqa" — izoh majburiy.
// - sheets_core_kit_time.png / sheets_core_kit_date[_dark].png — vaqt va sana g'ildiraklari.
//   (2026-11-23: oynalar iPhone xavfsiz hududi bilan — tepada 59, pastda 34 pt.)
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';

import 'preview_harness.dart';

String _g(String name) => 'assets/images/glyphs/$name.png';

DateTime _in(Duration d) => DateTime.now().toUtc().add(d);

const _question =
    "Ishdan noqonuniy bo'shatildim, oxirgi ikki oylik ish haqim to'lanmagan. Ish beruvchi buyruq nusxasini "
    "bermayapti. Sudga da'vo arizasi kerak — qaysi hujjatlarni yig'ishim kerak va muddat qancha?";

Widget _page(List<Widget> children) => Scaffold(
  appBar: AppBar(title: const Text('Core kit')),
  body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: children),
);

Widget _label(String text) => Builder(
  builder: (context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  ),
);

Widget _steps() => _page([
  _label("Tasdiq yo'li (bajarilgani belgili, hozirgisi amal bilan)"),
  AppCard(
    child: VerticalSteps(
      current: 1,
      nodeSize: 36,
      checkPassed: true,
      steps: [
        VerticalStep(image: _g('person'), title: 'Profil', text: "To'ldirilgan"),
        VerticalStep(
          image: _g('certificate'),
          title: 'Hujjatlar',
          text: 'Yuristlik diplomi — PDF yoki rasm, 15 MB gacha',
          action: InlineAction(label: 'Diplomni yuklash', icon: AppIcons.upload, onPressed: () {}),
        ),
        VerticalStep(image: _g('store'), title: 'Xizmatlar', text: "Yo'nalish va xizmatlarni tanlang"),
      ],
    ),
  ),
  _label('Jarayon tarixi (holat belgilari, halqa)'),
  const AppCard(
    child: VerticalSteps(
      current: 2,
      steps: [
        VerticalStep(title: 'So\'rov', text: 'Buyurtma berildi · 18.11.2026, 04:31', statusIndex: 0),
        VerticalStep(title: 'Qabul', text: 'Mutaxassis qabul qildi · 18.11.2026, 05:02', statusIndex: 1),
        VerticalStep(title: 'Jarayonda', text: 'Ish boshlandi · 18.11.2026, 09:12', statusIndex: 2, ring: 0.35),
        VerticalStep(title: 'Natija', text: 'Topshirish: 20.11.2026, 18:00', statusIndex: 3),
      ],
    ),
  ),
  _label('Bekor qilingan'),
  const AppCard(
    child: VerticalSteps(
      current: 1,
      steps: [
        VerticalStep(title: "So'rov", text: 'Buyurtma berildi · 18.11.2026, 04:31', statusIndex: 0),
        VerticalStep(title: 'Bekor qilindi', statusIndex: 0, closed: true),
      ],
    ),
  ),
]);

enum _F { all, answer, work, urgent, docs, done }

Widget _filters() {
  Widget bar(List<CapsuleFilter<_F>> items, _F value, {List<double> paddings = CapsuleFilterBar.defaultPaddings}) =>
      CapsuleFilterBar<_F>(items: items, value: value, onChanged: (_) {}, paddings: paddings);
  return _page([
    _label('Mijoz (doim 16 pt)'),
    bar(
      const [
        CapsuleFilter(value: _F.all, label: 'Hammasi', count: 12),
        CapsuleFilter(value: _F.work, label: 'Faol', count: 3),
        CapsuleFilter(value: _F.done, label: 'Yakunlangan', count: 9),
      ],
      _F.all,
      paddings: const [16],
    ),
    _label('Advokat — ixchamlashib bir qatorda'),
    bar(const [
      CapsuleFilter(value: _F.answer, label: 'Javob kerak', count: 3),
      CapsuleFilter(value: _F.work, label: 'Jarayonda', count: 6),
      CapsuleFilter(value: _F.done, label: 'Yakunlangan'),
    ], _F.answer),
    _label('Besh kapsula — keyingi qatorga o\'tadi'),
    bar(const [
      CapsuleFilter(value: _F.all, label: 'Hammasi', count: 15),
      CapsuleFilter(value: _F.work, label: 'Faol', count: 6),
      CapsuleFilter(value: _F.urgent, label: 'Tezkor', count: 2),
      CapsuleFilter(value: _F.docs, label: 'Hujjatlar', count: 4),
      CapsuleFilter(value: _F.done, label: 'Yakunlangan'),
    ], _F.urgent),
  ]);
}

Widget _quoteActions() => _page([
  _label('Iqtibos — yopiq (3 qator) va ochiq'),
  const QuoteBlock(_question, maxLines: 3, label: 'Mijoz savoli'),
  const SizedBox(height: 12),
  const QuoteBlock(_question, maxLines: 3, initiallyOpen: true),
  const SizedBox(height: 12),
  const QuoteBlock('Shartnomani bugun tekshirib bering, iloji bo\'lsa.'),
  _label('Och amallar'),
  InlineAction(label: 'Natijani topshirish', onPressed: () {}),
  const SizedBox(height: 8),
  InlineAction(label: 'Qayta yuklash', icon: AppIcons.upload, chevron: false, onPressed: () {}),
  const SizedBox(height: 8),
  const InlineAction(label: 'Nofaol amal', onPressed: null),
  const SizedBox(height: 8),
  InlineAction(label: 'Yuborilmoqda', busy: true, onPressed: () {}),
  const SizedBox(height: 8),
  InlineAction(label: 'Barcha buyurtmalar', expand: true, onPressed: () {}),
]);

Widget _countdowns() {
  Widget bar(Duration left, Duration? warn, {String title = 'Javob bering'}) => CaseCountdown(
    until: _in(left),
    warnBelow: warn,
    builder: (context, rest) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: StateBar(
        icon: AppIcons.hourglass,
        title: rest == Duration.zero ? 'Muddat tugadi' : title,
        text: warn == null ? 'Mijoz buyurtmasi (rang o\'zgarmaydi)' : "Muddat tugasa buyurtma operatorga o'tadi",
        time: formatCountdown(rest.inSeconds),
        tone: CaseCountdown.toneOf(context),
      ),
    ),
  );
  return _page([
    _label('Advokat: ko\'k → 5 daqiqadan kam qolganda qizil'),
    bar(const Duration(minutes: 24, seconds: 11), CaseCountdown.lawyerWarn),
    bar(const Duration(minutes: 4, seconds: 32), CaseCountdown.lawyerWarn),
    bar(const Duration(minutes: -1), CaseCountdown.lawyerWarn),
    _label('Mijoz (warnBelow yo\'q)'),
    bar(const Duration(minutes: 3, seconds: 5), null, title: 'Mutaxassis javobi kutilmoqda'),
  ]);
}

List<ReasonChoice> _reasons() => const [
  ReasonChoice(value: 'busy', label: 'Bandman', note: ReasonNote.none),
  ReasonChoice(value: 'not_my_specialization', label: 'Ixtisosligim emas'),
  ReasonChoice(value: 'region_far', label: 'Hudud uzoq'),
  ReasonChoice(value: 'documents_insufficient', label: 'Hujjatlar yetarli emas'),
  ReasonChoice(value: 'conflict_of_interest', label: "Manfaatlar to'qnashuvi"),
  ReasonChoice(value: 'sick_or_vacation', label: "Kasallik / ta'til"),
  ReasonChoice(value: 'other', label: 'Boshqa', note: ReasonNote.required),
];

Widget _sheetHost(Future<void> Function(BuildContext context) open) => Scaffold(
  body: Center(
    child: Builder(
      builder: (context) => FilledButton(onPressed: () => open(context), child: const Text('open')),
    ),
  ),
);

Future<void> _openSheet(WidgetTester tester, String name) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await captureCurrent(tester, name);
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('steps, filters, quote and actions, countdowns', (tester) async {
    await savePreview(tester, 'core_kit_steps', _steps(), size: const Size(393, 1250));
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, 'core_kit_filters', _filters(), size: const Size(393, 640));
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, 'core_kit_filters_320_x2', _filters(), size: const Size(320, 1100), textScale: 2);
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, 'core_kit_quote_actions', _quoteActions(), size: const Size(393, 1200));
    await tester.pumpWidget(const SizedBox());
    await savePreview(tester, 'core_kit_countdown', _countdowns(), size: const Size(393, 640));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reason sheet, time and date sheets', (tester) async {
    // 2026-11-23: oynalar iPhone'dagidek xavfsiz hudud bilan (tugmalar uy chizig'i ustida).
    _iphone(tester);
    Future<void> decline(BuildContext context) => showReasonSheet(
      context,
      icon: AppIcons.duoHandshake,
      title: 'Nega rad etasiz?',
      lead: "Sabab mijozga ko'rsatilmaydi — faqat tahlil uchun.",
      choices: _reasons(),
      initialChoice: 'busy',
      label: 'Izoh',
      requiredLabel: 'Izoh (majburiy)',
      requiredText: 'Sababni yozing',
      confirmLabel: 'Rad etish',
      busyLabel: 'Yuborilmoqda…',
      keepLabel: 'Orqaga',
      enableDrag: true,
      submit: (_, _) async {},
    );
    (await savePreview(tester, 'core_kit_sheet_host', _sheetHost(decline))).deleteSync();
    await _openSheet(tester, 'sheets_core_kit_reason');
    await tester.tap(find.text('Boshqa'));
    await tester.pumpAndSettle();
    await captureCurrent(tester, 'sheets_core_kit_reason_other');
    await tester.pumpWidget(const SizedBox());

    _iphone(tester);
    (await savePreview(
      tester,
      'core_kit_sheet_host',
      _sheetHost(
        (context) => showTimeSheet(
          context,
          title: 'Ish kuni boshlanishi',
          initial: const TimeOfDay(hour: 9, minute: 30),
          min: const TimeOfDay(hour: 7, minute: 0),
          max: const TimeOfDay(hour: 21, minute: 0),
          minuteStep: 5,
        ),
      ),
    )).deleteSync();
    await _openSheet(tester, 'sheets_core_kit_time');
    await tester.pumpWidget(const SizedBox());

    for (final dark in [false, true]) {
      _iphone(tester);
      (await savePreview(
        tester,
        'core_kit_sheet_host',
        _sheetHost(
          (context) => showDateSheet(
            context,
            title: 'Guvohnoma berilgan sana',
            initial: DateTime(2026, 9, 21),
            max: DateTime(2026, 11, 20),
          ),
        ),
        dark: dark,
      )).deleteSync();
      await _openSheet(tester, dark ? 'sheets_core_kit_date_dark' : 'sheets_core_kit_date');
      await tester.pumpWidget(const SizedBox());
    }
  });
}

/// iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
void _iphone(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
}
