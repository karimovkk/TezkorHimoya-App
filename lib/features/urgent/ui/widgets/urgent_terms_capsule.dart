import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_capsule_summary.dart';

/// "Xizmat shartlari" — ochiladigan kapsula (xizmat sahifasidagi
/// `InfoCapsule`): yopiq holatda ostida qisqa qiymat ("30 daqiqa", chatda
/// "yozma", video va chatli xizmatda "30 daqiqa · yozma"); ochilganda —
/// katalogdagi shartlar (`GET /urgent-advokat/catalog`):
/// - guruhda — advokatlar soni (katalog chegarasi);
/// - uchrashuv davomiyligi (uchrashuvli kanalda);
/// - aloqa turi (darhol qo'ng'iroqli xizmatda yo'q — uni "Qanday bog'lanadi"
///   tushuntiradi).
class UrgentTermsCapsule extends StatelessWidget {
  const UrgentTermsCapsule({super.key, required this.service, required this.catalog, this.initiallyOpen = false});

  final UrgentService service;
  final UrgentCatalog catalog;
  final bool initiallyOpen;

  static int _minutes(UrgentService s) {
    for (final ch in s.channels) {
      final m = s.minutesFor(ch);
      if (m > 0) return m;
    }
    return 0;
  }

  static bool _hasChat(UrgentService s) => s.channels.contains(UrgentChannels.chat);

  /// Yopiq kapsula ostidagi qisqa qiymat.
  static String summaryOf(AppLocalizations l, UrgentService s) {
    final minutes = _minutes(s);
    return [if (minutes > 0) urgentKeep(l.urgentMinutesN(minutes)), if (_hasChat(s)) l.urgentKindMetaChat].join(' · ');
  }

  /// Kapsula ichidagi qatorlar (nom, qiymat).
  static List<(String, String)> rowsOf(AppLocalizations l, UrgentService s) {
    final minutes = _minutes(s);
    final chatOnly = s.channels.length == 1 && s.channels.single == UrgentChannels.chat;
    return [
      if (s.isGroup) (l.urgentLawyerCount, l.urgentLawyerRange(s.minLawyers, s.maxLawyers)),
      if (minutes > 0) (l.urgentMeetingLen, urgentKeep(l.urgentMinutesN(minutes))),
      if (!s.immediateCall)
        (
          l.urgentChannel,
          chatOnly ? l.urgentChatWritten : [for (final ch in s.channels) UrgentLabels.channel(l, ch)].join(', '),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = rowsOf(l, service);
    if (rows.isEmpty) return const SizedBox.shrink();
    final summary = summaryOf(l, service);
    return LayoutBuilder(
      builder: (context, c) => InfoCapsule(
        icon: AppIcons.schedule,
        title: l.urgentServiceTerms,
        summary: summary.isEmpty ? '' : urgentCapsuleSummary(context, summary, c.maxWidth),
        initiallyOpen: initiallyOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final (label, value) in rows) UrgentTermRow(label: label, value: value)],
        ),
      ),
    );
  }
}

/// "Nom — qiymat" qatori (Buyurtmalardagi tafsilot qatori kabi): qiymat o'ng
/// chetda; bir qatorga sig'masa (tor ekran, katta matn) — nom ostida.
/// Hech narsa kesilmaydi.
class UrgentTermRow extends StatelessWidget {
  const UrgentTermRow({super.key, required this.label, required this.value, this.strong = false});

  final String label;
  final String value;

  /// Qiymat qalin va kattaroq.
  final bool strong;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final valueStyle = strong
        ? theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: LayoutBuilder(
          builder: (context, c) {
            final painter = TextPainter(
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            );
            double width(String s, TextStyle style) {
              painter
                ..text = TextSpan(text: s, style: style)
                ..layout();
              return painter.width;
            }

            final inline = width(label, muted) + _gap + width(value, valueStyle) <= c.maxWidth;
            painter.dispose();
            if (!inline) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: muted),
                  const SizedBox(height: 2),
                  Text(value, style: valueStyle),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: Text(label, style: muted)),
                const SizedBox(width: _gap),
                Text(value, textAlign: TextAlign.end, style: valueStyle),
              ],
            );
          },
        ),
      ),
    );
  }
}
