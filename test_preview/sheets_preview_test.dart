// Pastki oynalar ko'rinishi (2026-11-23, egasi: "bottom modalkalar dizaynini
// to'g'irlab chiq"): har oyna turi — 320 / 393 / 430 pt × uz / uz_Cyrl / ru / en
// × matn ×1 / ×2 × yorug' / qorong'i, iPhone'dagidek xavfsiz hudud (tepada 59,
// pastda 34 pt). Hammasi bitta qobiqdan ([showActionSheet]): ildiz navigatori,
// tepada 48 pt (sudraladiganida — tutqich), tugmalar uy chizig'i ustida.
//
//   flutter test test_preview/sheets_preview_test.dart
//   → build/previews/sheets_<tur>_<en>_<til>_x<matn>[_dark].png
//
// Turlar: action (tasdiq — "Qabul qilasizmi?"), discard ("Saqlanmagan
// o'zgarishlar"), confirm (`confirmDialog` — sessiyani yopish), reason (rad
// etish sabablari, ChoicePills), choice (ish holati — ChoicePills va maydonlar),
// select (xizmat "⋮" amallari), time (vaqt g'ildiraklari), language (til).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/language_picker.dart';
import 'package:tezkor_himoya_app/core/widgets/reason_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/time_sheet.dart';

import 'preview_harness.dart';

const _widths = [320.0, 393.0, 430.0];
const _langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const _scales = [1.0, 2.0];

/// Rad etish sabablari (advokatning javobi; `DeclineReasons.codes` tartibida).
List<ReasonChoice> _reasons(AppLocalizations l) => [
  ReasonChoice(value: 'busy', label: l.sellerWorkReasonBusy),
  ReasonChoice(value: 'not_my_specialization', label: l.sellerWorkReasonNotMySpecialization),
  ReasonChoice(value: 'region_far', label: l.sellerWorkReasonRegionFar),
  ReasonChoice(value: 'documents_insufficient', label: l.sellerWorkReasonDocumentsInsufficient),
  ReasonChoice(value: 'conflict_of_interest', label: l.sellerWorkReasonConflictOfInterest),
  ReasonChoice(value: 'sick_or_vacation', label: l.sellerWorkReasonSickOrVacation),
  ReasonChoice(value: 'other', label: l.sellerWorkReasonOther, note: ReasonNote.required),
];

/// Oyna turlari: nom → ochuvchi.
final _kinds = <String, void Function(BuildContext context, AppLocalizations l)>{
  'action': (c, l) => showActionSheet<bool>(
    c,
    builder: (s) => ActionSheet(
      icon: AppIcons.duoHandshake,
      title: l.sellerWorkAcceptConfirmTitle,
      lead: l.sellerWorkAcceptConfirmText,
      confirmLabel: l.sellerWorkAcceptConfirmYes,
      onConfirm: () => Navigator.of(s).pop(true),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(s).pop(false),
    ),
  ),
  'discard': (c, l) => showDiscardSheet(c),
  'confirm': (c, l) => confirmDialog(
    c,
    icon: AppIcons.duoDevices,
    title: l.profileSessionRevokeTitle,
    message: l.profileSessionRevokeText,
    confirmLabel: l.profileSessionRevoke,
    danger: true,
  ),
  'reason': (c, l) => showReasonSheet(
    c,
    icon: AppIcons.duoWarning,
    title: l.sellerKitDeclineTitle,
    lead: l.sellerWorkDeclineLead,
    choices: _reasons(l),
    initialChoice: 'documents_insufficient',
    label: l.sellerWorkDeclineNote,
    requiredLabel: l.sellerWorkDeclineNoteRequired,
    hint: l.sellerWorkDeclineNotePh,
    confirmLabel: l.sellerWorkDecline,
    busyLabel: l.sellerWorkDecline,
    keepLabel: l.commonBack,
    enableDrag: true,
    submit: (_, _) async {},
  ),
  'choice': (c, l) => showActionSheet<void>(c, enableDrag: false, builder: (s) => _CaseSheet(l: l)),
  'select': (c, l) => showSelectSheet<String>(
    c,
    title: l.sellerCabinetServiceMore,
    options: [
      SelectOption(value: 'edit', label: l.commonEdit, icon: AppIcons.edit),
      SelectOption(value: 'rules', label: l.sellerServicesV3RulesFix, icon: AppIcons.policy),
      SelectOption(value: 'pause', label: l.sellerServicesV3ActionPause, icon: AppIcons.pauseCircle),
      SelectOption(value: 'delete', label: l.commonDelete, icon: AppIcons.delete, destructive: true),
    ],
  ),
  'time': (c, l) =>
      showTimeSheet(c, title: l.sellerProfileV3TimeStart, initial: const TimeOfDay(hour: 9, minute: 30), minuteStep: 5),
  'language': (c, l) => showLanguageSheet(c, current: AppLanguage.uz),
};

/// Ish holati oynasi (CaseEditSheet ko'rinishi, provayderlarsiz): ChoicePills va ikki maydon.
class _CaseSheet extends StatefulWidget {
  const _CaseSheet({required this.l});

  final AppLocalizations l;

  @override
  State<_CaseSheet> createState() => _CaseSheetState();
}

class _CaseSheetState extends State<_CaseSheet> {
  String _status = 'court';

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final theme = Theme.of(context);
    return ActionSheet(
      icon: AppIcons.duoGavel,
      title: l.sellerWorkV3CaseUpdate,
      confirmLabel: l.commonSave,
      onConfirm: () => Navigator.of(context).pop(),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        Text(l.sellerWorkCaseStatus, style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        ChoicePills<String>(
          options: [
            ChoiceOption(value: 'active', label: l.sellerWorkStatusActive),
            ChoiceOption(value: 'investigation', label: l.sellerWorkStatusInvestigation),
            ChoiceOption(value: 'court', label: l.sellerWorkStatusCourt),
            ChoiceOption(value: 'appeal', label: l.sellerWorkStatusAppeal),
            ChoiceOption(value: 'archived', label: l.sellerWorkStatusArchived),
          ],
          value: _status,
          onChanged: (v) => setState(() => _status = v),
        ),
        const SizedBox(height: 18),
        AppTextField(label: l.sellerWorkCaseStage, hint: l.sellerWorkCaseStagePh),
      ],
    );
  }
}

/// Oynani ochadigan sahifa ([open] tugmasi).
class _Host extends StatelessWidget {
  const _Host({required this.open});

  final void Function(BuildContext context, AppLocalizations l) open;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tezkor Himoya')),
    body: Center(
      child: Builder(
        builder: (context) =>
            TextButton(onPressed: () => open(context, AppLocalizations.of(context)), child: const Text('open')),
      ),
    ),
  );
}

/// Ochiq oyna yopiladi ("orqaga" — oyna yopilmaydigan holat bu yerda yo'q).
Future<void> _closeSheet(WidgetTester tester) async {
  await _back(tester);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final dark in [false, true]) {
    for (final width in _widths) {
      for (final lang in _langs) {
        for (final scale in _scales) {
          final tag = '${width.toInt()}_${lang}_x${scale.toInt()}${dark ? '_dark' : ''}';
          testWidgets('sheets $tag', (tester) async {
            // iPhone'dagidek xavfsiz hudud: tepada 59 pt (Dynamic Island), pastda 34 pt (uy chizig'i).
            tester.view.padding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
            tester.view.viewPadding = const FakeViewPadding(top: 59 * 3, bottom: 34 * 3);
            var kind = '';
            final file = await savePreview(
              tester,
              'sheets_host_$tag',
              _Host(open: (context, l) => _kinds[kind]!(context, l)),
              lang: lang,
              dark: dark,
              size: Size(width, 852),
              textScale: scale,
              settle: const Duration(milliseconds: 600),
            );
            file.deleteSync();
            for (final k in _kinds.keys) {
              kind = k;
              await tester.tap(find.text('open'));
              await captureCurrent(tester, 'sheets_${k}_$tag', frames: 3);
              expect(tester.takeException(), isNull, reason: '$k $tag');
              await _closeSheet(tester);
            }
          });
        }
      }
    }
  }
}

/// "Orqaga" (tizim tugmasi kabi): ildiz navigatorida eng ustidagi oyna yoki sahifa
/// (`PopScope` hisobga olinadi — saqlanmagan o'zgarishda oyna so'raydi).
Future<void> _back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
