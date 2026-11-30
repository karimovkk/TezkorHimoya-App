// Dizayn asosi (2026-11-24, egasi: "yetim elementlar, avtomatik yonib
// qolgan filtr, shablon ko'rinishli forma va oddiy modalkalar bo'lmasin"):
// forma to'plami, bir qatorli filtr, FilterSwitcher va pastki oyna —
// iPhone 11 Pro o'lchamida (375 × 812 pt, xavfsiz hudud 44 / 34), haqiqiy
// shriftlar bilan:
//
//   flutter test test_preview/form_kit_preview_test.dart
//   → build/previews/kit_*.png
//
// OLDIN / KEYIN taxtalari egasining skrinshotlari bilan:
// kit_form_before_after.png (image copy 56), kit_filter_before_after.png
// (image copy 54). Tarmoq yo'q.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';

import 'fakes/form_kit_demo.dart';
import 'preview_harness.dart';

/// Telefon: o'lcham va xavfsiz hudud (tepada / pastda).
typedef _Phone = ({Size size, double top, double bottom});

const _Phone _iphone11Pro = (size: Size(375, 812), top: 44, bottom: 34);
const _Phone _se = (size: Size(320, 568), top: 20, bottom: 0);

void _insets(WidgetTester tester, _Phone phone) {
  final insets = FakeViewPadding(top: phone.top * 3, bottom: phone.bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}

/// Joriy kadr (vaqtni surmasdan) — `build/previews/<name>.png`.
Future<void> _grab(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Sahifa boshqa sahifa ustida ochiladi ("orqaga" ko'rinadi), ilovadagidek.
class _Pushed extends StatefulWidget {
  const _Pushed(this.child);

  final Widget child;

  @override
  State<_Pushed> createState() => _PushedState();
}

class _PushedState extends State<_Pushed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => widget.child));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> _form(
  WidgetTester tester,
  String name, {
  String lang = 'uz',
  double scale = 1,
  bool dark = false,
  _Phone phone = _iphone11Pro,
  Widget demo = const FormKitDemo(),
}) async {
  // Har rasm toza ilovadan (oldingi surish va holat qolmasin).
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  _insets(tester, phone);
  await savePreview(tester, name, _Pushed(demo), lang: lang, textScale: scale, dark: dark, size: phone.size);
}

/// Filtr namunalari sahifasi: sig'adi, ixchamlashadi, suriladi (tanlangan —
/// boshida va oxirida), tezkor tanlov.
class _FilterBoard extends StatelessWidget {
  const _FilterBoard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    String t(String uz, String ru, String en) => demoText(locale, uz: uz, ru: ru, en: en);
    final theme = Theme.of(context);
    Widget caption(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Text(s, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
    List<CapsuleFilter<int>> tasks() => [
      CapsuleFilter(value: 0, label: l.commonAll, count: 3),
      CapsuleFilter(value: 1, label: t('Bugun', 'Сегодня', 'Today'), count: 0),
      CapsuleFilter(value: 2, label: t('Bajarilishi kerak', 'К выполнению', 'To do'), count: 0),
      CapsuleFilter(value: 3, label: t('Jarayonda', 'В работе', 'In progress'), count: 1),
      CapsuleFilter(value: 4, label: t('Tekshiruvda', 'На проверке', 'In review'), count: 0),
      CapsuleFilter(value: 5, label: t('Bajarildi', 'Выполнено', 'Done'), count: 2),
    ];
    const pad = EdgeInsets.symmetric(horizontal: 16);
    return Scaffold(
      appBar: AppBar(title: Text(t('Filtr qatori', 'Строка фильтров', 'Filter row'))),
      body: ListView(
        children: [
          caption(t("Sig'adi — joyida", 'Помещается — стоит на месте', 'Fits — stays put')),
          CapsuleFilterBar<int>(
            padding: pad,
            items: [
              CapsuleFilter(value: 0, label: l.commonAll, count: 12),
              CapsuleFilter(value: 1, label: t('Faol', 'Активные', 'Active'), count: 5),
              CapsuleFilter(value: 2, label: t('Yakunlangan', 'Завершённые', 'Completed'), count: 7),
            ],
            value: 0,
            onChanged: (_) {},
          ),
          caption(
            t(
              "Sig'maydi — bitta qator, cheti so'nadi",
              'Не помещается — одна строка, край затухает',
              'Too long — one row, the edge fades',
            ),
          ),
          CapsuleFilterBar<int>(padding: pad, items: tasks(), value: 0, onChanged: (_) {}),
          caption(
            t(
              "Tanlangani o'zi ko'rinadigan joyga keladi",
              'Выбранный сам прокручивается в поле зрения',
              'The selected one scrolls into view',
            ),
          ),
          CapsuleFilterBar<int>(padding: pad, items: tasks(), value: 5, onChanged: (_) {}),
          caption(t('Tezkor tanlov (formada)', 'Быстрый выбор (в форме)', 'Quick choice (in a form)')),
          FormQuickChips<int>(
            padding: pad,
            items: [
              (0, l.calendarToday),
              (1, t('Ertaga', 'Завтра', 'Tomorrow')),
              (2, t('Keyingi hafta', 'Через неделю', 'Next week')),
            ],
            value: 1,
            onChanged: (_) {},
          ),
        ],
      ),
    );
  }
}

/// FilterSwitcher namunasi: "Hammasi" (5 ta karta) → "Faol" (2 ta).
class _SwitchDemo extends StatefulWidget {
  const _SwitchDemo();

  @override
  State<_SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<_SwitchDemo> {
  var _filter = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    String t(String uz, String ru, String en) => demoText(locale, uz: uz, ru: ru, en: en);
    final theme = Theme.of(context);
    final all = [
      t("Da'vo arizasini tayyorlash", 'Подготовить иск', 'Draft the claim'),
      t("Mijoz bilan qo'ng'iroq", 'Звонок клиенту', 'Call the client'),
      t('Sud majlisiga hujjatlar', 'Документы к заседанию', 'Hearing documents'),
      t('Apellyatsiya muddati', 'Срок апелляции', 'Appeal deadline'),
      t('Shartnomani tekshirish', 'Проверить договор', 'Review the contract'),
    ];
    final shown = _filter == 0 ? all : all.sublist(1, 3);
    return Scaffold(
      appBar: AppBar(title: Text(t('Vazifalarim', 'Мои задачи', 'My tasks'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          CapsuleFilterBar<int>(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            items: [
              CapsuleFilter(value: 0, label: l.commonAll, count: 5),
              CapsuleFilter(value: 1, label: t('Jarayonda', 'В работе', 'In progress'), count: 2),
              CapsuleFilter(value: 2, label: t('Bajarildi', 'Выполнено', 'Done'), count: 0),
            ],
            value: _filter,
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FilterSwitcher(
              filterKey: _filter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in shown) ...[
                    AppCard(
                      child: Row(
                        children: [
                          Icon(AppIcons.checklist, color: theme.colorScheme.primary),
                          const SizedBox(width: 12),
                          Expanded(child: Text(s, style: theme.textTheme.titleSmall)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// OLDIN (egasi skrinshoti) va KEYIN (shu kodning rasmi) — yonma-yon.
Widget _board(String before, String after, String beforeLabel, String afterLabel) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    Widget pane(String label, String path) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(child: Image.memory(File(path).readAsBytesSync(), fit: BoxFit.contain)),
        ],
      ),
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [pane(beforeLabel, before), const SizedBox(width: 16), pane(afterLabel, after)]),
      ),
    );
  },
);

void main() {
  setUpAll(loadPreviewFonts);

  group('form', () {
    testWidgets('"Yangi voqea" with the kit (uz, ru, ×1.3, dark, 320)', (tester) async {
      await _form(tester, 'kit_form_new_event');
      await _form(tester, 'kit_form_new_event_ru', lang: 'ru');
      await _form(tester, 'kit_form_new_event_x1.3', scale: 1.3);
      await _form(tester, 'kit_form_new_event_cyrl', lang: 'uz_Cyrl');
      await _form(tester, 'kit_form_new_event_dark', dark: true);
      await _form(tester, 'kit_form_new_event_320', phone: _se);
    });

    testWidgets('scrolled: the title moves into the app bar; errors; the save bar states', (tester) async {
      await _form(tester, 'kit_form_errors', demo: const FormKitDemo(showErrors: true, day: null));
      await tester.drag(find.byType(ListView), const Offset(0, -420));
      await tester.pumpAndSettle();
      await _grab(tester, 'kit_form_scrolled');
      await _form(tester, 'kit_form_saving', demo: const FormKitDemo(saveState: FormSaveState.busy));
      await _form(tester, 'kit_form_saved', demo: const FormKitDemo(saveState: FormSaveState.done));
    });

    testWidgets('before / after board (image copy 56)', (tester) async {
      await _form(tester, 'kit_form_after_plain');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await savePreview(
        tester,
        'kit_form_before_after',
        _board('design/references/image copy 56.png', 'build/previews/kit_form_after_plain.png', 'Oldin', 'Keyin'),
        size: const Size(800, 900),
      );
    });
  });

  group('filter', () {
    testWidgets('one row: fits, scrolls with a fade, selected in view, quick chips', (tester) async {
      _insets(tester, _iphone11Pro);
      await savePreview(tester, 'kit_filter_rows', const _FilterBoard(), size: _iphone11Pro.size);
      await savePreview(tester, 'kit_filter_rows_ru', const _FilterBoard(), size: _iphone11Pro.size, lang: 'ru');
      await savePreview(tester, 'kit_filter_rows_x2', const _FilterBoard(), size: _iphone11Pro.size, textScale: 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await savePreview(
        tester,
        'kit_filter_before_after',
        _board('design/references/image copy 54.png', 'build/previews/kit_filter_rows.png', 'Oldin', 'Keyin'),
        size: const Size(800, 900),
      );
    });

    testWidgets('FilterSwitcher frames: «Hammasi» → «Jarayonda»', (tester) async {
      _insets(tester, _iphone11Pro);
      await savePreview(tester, 'kit_switcher_0', const _SwitchDemo(), size: _iphone11Pro.size);
      await tester.tap(find.text('Jarayonda'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      await _grab(tester, 'kit_switcher_1');
      await tester.pump(const Duration(milliseconds: 90));
      await _grab(tester, 'kit_switcher_2');
      await tester.pump(const Duration(milliseconds: 80));
      await _grab(tester, 'kit_switcher_3');
      await tester.pumpAndSettle();
      await _grab(tester, 'kit_switcher_4');
    });
  });

  group('sheet', () {
    testWidgets('action sheet: rising content mid-open, then settled', (tester) async {
      _insets(tester, _iphone11Pro);
      await savePreview(
        tester,
        'kit_sheet_page',
        Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showActionSheet<void>(
                  context,
                  builder: (sheet) => ActionSheet(
                    icon: AppIcons.duoCalendar,
                    title: demoText(
                      Localizations.localeOf(sheet),
                      uz: "Voqeani o'chirasizmi?",
                      ru: 'Удалить событие?',
                      en: 'Delete the event?',
                    ),
                    lead: demoText(
                      Localizations.localeOf(sheet),
                      uz: "«Sud majlisi» kalendardan o'chiriladi.",
                      ru: '«Судебное заседание» будет удалено из календаря.',
                      en: '“Court hearing” will be removed from the calendar.',
                    ),
                    danger: true,
                    dangerIcon: false,
                    confirmLabel: AppLocalizations.of(sheet).calendarActionDelete,
                    onConfirm: () {},
                    cancelLabel: AppLocalizations.of(sheet).commonBack,
                    onCancel: () {},
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        size: _iphone11Pro.size,
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 170));
      await _grab(tester, 'kit_sheet_opening');
      await tester.pumpAndSettle();
      await _grab(tester, 'kit_sheet_open');
    });
  });
}
