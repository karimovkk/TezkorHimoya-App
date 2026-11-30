import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/case_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "Mening ishlarim" ish kartasi (2026-11-21, advokat v3 "A") — mijozning
/// tasdiqlangan "Jarayondagi ishlar" kartasi ([CaseCard]): chapda "ISH" va
/// ish raqami (sahifada bosilsa nusxalanadi), o'ngda "Mijoz", ismi va avatar
/// (ism noma'lum bo'lsa — blok yo'q); ish turi (ro'yxatda; sahifada —
/// sarlavhada); holat qatori ([CaseJobStateBar]: holat va bosqich, muddat va
/// qolgan vaqt) va "Keyingi qadam: …"; [footer] — sahifadagi amal.
///
/// Holat chiziqli emas (tergov, sud, apellyatsiya…) — 4 qadamli kuzatuv yo'q.
class CaseJobCard extends StatelessWidget {
  const CaseJobCard({
    super.key,
    required this.item,
    required this.clientName,
    this.detail = false,
    this.footer = const [],
    this.onTap,
  });

  final SellerCase item;

  /// Mijoz ismi ('' — noma'lum).
  final String clientName;
  final bool detail;
  final List<Widget> footer;
  final VoidCallback? onTap;

  /// Ish raqami: `case_number`, bo'lmasa `work_id`.
  static String numberOf(SellerCase c) => c.caseNumber.isNotEmpty ? c.caseNumber : c.workId;

  /// Ish nomi: turi yoki sarlavhasi.
  static String titleOf(AppLocalizations l, SellerCase c) =>
      [c.caseType, c.title].firstWhere((s) => s.isNotEmpty, orElse: () => l.sellerWorkMyCases);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = item;
    final number = numberOf(c);
    return CaseCard(
      onTap: onTap,
      header: workCaseHeader(
        context,
        number: number,
        client: clientName,
        copy: detail,
        title: detail
            ? null
            : HyphenWrapText(titleOf(l, c), style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
      ),
      footer: [
        CaseJobStateBar(item: c),
        if (c.nextAction.isNotEmpty) _NextStep(text: c.nextAction),
        ...footer,
      ],
      footerGap: 14,
    );
  }
}

/// Ish holati — karta ichidagi qator: holat belgisi, "Sud · Birinchi
/// instansiya", "Muddat: 21.11.2026, 10:00" va qolgan vaqt ("20 soat").
/// Muddat o'tgan yoki 5 daqiqadan kam qolgan — qizil (advokat sanoqlari
/// qoidasi); oxirgi soatda daqiqalab yangilanadi, ko'rinmasa — to'xtaydi.
/// Yopilgan ish — kulrang, vaqtsiz.
class CaseJobStateBar extends StatelessWidget {
  const CaseJobStateBar({super.key, required this.item});

  final SellerCase item;

  /// Holat belgisi (bir rangli glif).
  static IconData iconOf(String status) => switch (status.trim().toLowerCase()) {
    'new' => AppIcons.inbox,
    'investigation' => AppIcons.policy,
    'court' || 'appeal' => AppIcons.gavel,
    'completed' => AppIcons.documentDone,
    'archived' => AppIcons.folder,
    _ => AppIcons.experience,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = item;
    final status = c.status.isNotEmpty ? c.status : 'active';
    final title = [WorkLabels.status(l, status), if (c.stage.isNotEmpty) c.stage].join(workSep);
    final due = c.deadlineAt;
    final text = due == null ? '' : l.sellerWorkCaseDue(formatDateTime(due));
    StateBar bar({String time = '', StateBarTone tone = StateBarTone.info}) =>
        StateBar(icon: iconOf(status), title: title, text: text, time: time, tone: tone);
    if (CaseRules.closed(c)) return bar(tone: StateBarTone.neutral);
    if (due == null) return bar();
    final left = due.difference(DateTime.now().toUtc());
    if (left <= Duration.zero) return bar(time: l.sellerWorkOverdue, tone: StateBarTone.danger);
    if (left > const Duration(hours: 1)) return bar(time: workLeft(l, left));
    return CaseCountdown(
      until: due,
      warnBelow: CaseCountdown.lawyerWarn,
      builder: (context, left) => bar(
        time: left > Duration.zero ? workLeft(l, left) : l.sellerWorkOverdue,
        tone: CaseCountdown.toneOf(context),
      ),
    );
  }
}

/// "Keyingi qadam: …" — yorliq kulrang, matn qalin; o'raladi, kesilmaydi.
class _NextStep extends StatelessWidget {
  const _NextStep({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${l.sellerWorkCaseNextAction}: ',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
          TextSpan(
            text: text,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurface, height: 1.4),
    );
  }
}
