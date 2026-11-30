import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_capsule_summary.dart';

/// "Qanday bog'lanadi" — ochiladigan kapsula: yopiq holatda qisqa javob
/// ("Qo'ng'iroq · video ham mumkin", "Navbat orqali · video uchrashuv"), ochilganda
/// 2–3 ta belgili qator — xizmat turiga qarab (katalog bayroqlaridan, GM
/// 2026-11-23: va'da bitta va rost, xizmat nomi bilan zid emas):
/// - darhol xizmat (`immediate_call` — shoshilinch, YTH): bo'sh navbatchi advokat
///   bo'lsa darhol ulanadi; hammasi band bo'lsa navbatga qo'yiladi va advokat o'zi
///   qo'ng'iroq qiladi (`immediate_call` bor, `call_session` yo'q). Qo'ng'iroq
///   ovozli ochiladi (`call_session.call_type: audio`), kamerani suhbat ichida
///   yoqish mumkin — backend uni videoga o'tkazadi (`camera_enabled` →
///   `call_type: video`). Shuning uchun "kamera yoqilmaydi" deyilmaydi;
/// - guruh (`callcenter_operator_schedules_group`): advokatlar va vaqtni Tezkor
///   Himoya (operator) belgilaydi; video yoki chat;
/// - video yoki chat tanlanadigan xizmat (yakka ikkinchi fikr);
/// - faqat chat; oddiy video uchrashuv (navbat orqali).
///
/// Fayllar haqidagi eslatma — vaziyat maydoni ostida (takrorlanmaydi).
class UrgentConnectCapsule extends StatelessWidget {
  const UrgentConnectCapsule({super.key, required this.service, required this.catalog, this.initiallyOpen = false});

  final UrgentService service;
  final UrgentCatalog catalog;
  final bool initiallyOpen;

  static bool _chatOnly(UrgentService s) => s.channels.length == 1 && s.channels.single == UrgentChannels.chat;

  /// Kapsula belgisi.
  static IconData iconOf(UrgentService s) {
    if (s.immediateCall) return AppIcons.smartphone;
    if (s.isGroup) return AppIcons.group;
    if (_chatOnly(s)) return AppIcons.chat;
    return AppIcons.video;
  }

  /// Yopiq kapsula ostidagi qisqa javob.
  static String summaryOf(AppLocalizations l, UrgentService s) {
    if (s.immediateCall) return l.urgentServiceHowCall;
    if (s.isGroup) return l.urgentServiceHowGroup;
    if (s.channels.length > 1) return l.urgentServiceHowChoice;
    if (_chatOnly(s)) return l.urgentServiceHowChat;
    return l.urgentServiceHowVideo;
  }

  /// Kapsula ichidagi qatorlar (belgi va matn).
  static List<(IconData, String)> linesOf(AppLocalizations l, UrgentService s, UrgentCatalog catalog) {
    final videoMinutes = s.minutesFor(UrgentChannels.video);
    final duration = l.urgentMinutesN(videoMinutes > 0 ? videoMinutes : catalog.meetingDefaultMinutes);
    if (s.immediateCall) {
      // Va'da (bo'sh bo'lsa — darhol; band bo'lsa — navbat va qayta qo'ng'iroq),
      // keyin aloqa turi (ovozli boshlanadi, kamera — suhbatda).
      return [
        (AppIcons.bolt, l.urgentOnDuty),
        (AppIcons.hourglass, l.urgentServiceQueuedCall),
        (AppIcons.video, l.urgentKindAudioNote),
      ];
    }
    if (s.isGroup) {
      return [
        (AppIcons.group, l.urgentNextGroup),
        if (s.channels.length > 1) (AppIcons.video, l.urgentServiceChoiceHow(duration)),
      ];
    }
    if (s.channels.length > 1) {
      return [(AppIcons.video, l.urgentServiceChoiceHow(duration)), (AppIcons.hourglass, l.urgentDeliveryPool)];
    }
    if (_chatOnly(s)) {
      return [(AppIcons.chat, l.urgentServiceChatHow), (AppIcons.hourglass, l.urgentDeliveryPool)];
    }
    return [(AppIcons.hourglass, l.urgentDeliveryPool), (AppIcons.video, l.urgentServiceVideoMeeting(duration))];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, c) => InfoCapsule(
        icon: iconOf(service),
        title: l.urgentServiceHow,
        summary: urgentCapsuleSummary(context, summaryOf(l, service), c.maxWidth),
        initiallyOpen: initiallyOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final (icon, text) in linesOf(l, service, catalog)) _Line(icon: icon, text: text)],
        ),
      ),
    );
  }
}

/// Kapsula ichidagi qator: fonsiz bir rangli glif va matn.
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: IconTile(icon: icon, size: 28)),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.35)),
            ),
          ),
        ],
      ),
    );
  }
}
