import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/support/data/models/business_hours.dart';
import 'package:tezkor_himoya_app/features/support/logic/business_hours_provider.dart';

/// Yordam markazi tepasidagi aloqa kartasi (web `SupportHub` — ish vaqti
/// belgisi va «Qo'ng'iroq qilish»): qo'ng'iroq markazi, hozirgi holat
/// (`GET /calendar/business-hours`; o'qilmasa — Du–Sha 09:00–19:00), jadval
/// va telefon raqami bilan tugma (`Links.call`). Holat ilovaga qaytilganda
/// qayta hisoblanadi (tinch turganda kadr yo'q).
class SupportContactCard extends ConsumerStatefulWidget {
  const SupportContactCard({super.key});

  @override
  ConsumerState<SupportContactCard> createState() => _SupportContactCardState();
}

class _SupportContactCardState extends ConsumerState<SupportContactCard> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  Future<void> _call() async {
    final l = AppLocalizations.of(context);
    final ok = await Links.call(Env.hotline);
    if (!ok && mounted) showSnack(context, l.supportCallUsFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bh = ref.watch(businessHoursProvider).value ?? BusinessHours.fallback;
    final status = businessStatusOf(bh, DateTime.now().toUtc());
    final statusText = switch (status) {
      BusinessStatus.open => l.supportHoursOpen,
      BusinessStatus.closed => l.supportHoursClosed,
      BusinessStatus.dayOff => l.supportHoursDayOff,
    };
    final open = status == BusinessStatus.open;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.support, size: 40, selected: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.supportCallCenter, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: open ? cs.primary : cs.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                            child: const SizedBox.square(dimension: 8),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            statusText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: open ? cs.primary : cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(supportScheduleText(l, bh), style: muted),
                    const SizedBox(height: 4),
                    // Raqam bitta bo'lak — sig'masa shrift kichrayadi.
                    FitText(
                      Env.hotline.replaceAll(' ', '\u00A0'),
                      style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          WideButton(label: l.supportCallUs, icon: AppIcons.call, kind: WideButtonKind.secondary, onPressed: _call),
        ],
      ),
    );
  }
}

/// Jadval: "Du–Sha, 09:00–19:00 (Toshkent vaqti)" (kunlar ketma-ket bo'lsa
/// oraliq, aks holda vergul bilan; web `BusinessHoursBadge`).
String supportScheduleText(AppLocalizations l, BusinessHours bh) {
  final names = [
    l.supportDayMon,
    l.supportDayTue,
    l.supportDayWed,
    l.supportDayThu,
    l.supportDayFri,
    l.supportDaySat,
    l.supportDaySun,
  ];
  String name(int d) => names[(d - 1).clamp(0, 6)];
  final days = bh.days;
  final run = days.length > 1 && [for (var i = 1; i < days.length; i++) days[i] == days[i - 1] + 1].every((x) => x);
  final text = run ? '${name(days.first)}–${name(days.last)}' : days.map(name).join(', ');
  return l.supportHoursSchedule(text, bh.start, bh.end);
}
