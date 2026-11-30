import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_areas.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_capsule_summary.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_result_view.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

/// "So'rov tafsilotlari" kapsulasining ichi: mijoz yozgan matn, sohalar
/// ([UrgentAreas.label]),
/// aloqa turi, qo'ng'iroq (ish kartasidagi holat qatori ko'rsatmasa — jonli
/// yoki uchrashuvda tugagan qo'ng'iroq o'sha qatorda), advokatlar guruhi (hamma
/// ism; so'ralgan soni — faqat hammasi hali biriktirilmagan bo'lsa), uchrashuv
/// vaqti va davomiyligi, biriktirilgan fayllar va ovozli xabarlar (Bearer bilan
/// ochiladi); operator yaratgan bo'lsa — shu haqida qator.
///
/// Xizmat nomi — sahifa sarlavhasida; ish raqami va advokat ismi — ish
/// kartasida, holat — kartadagi holat qatorida: bu yerda takrorlanmaydi.
/// Mijoz matni o'girilmaydi. Har qiymat nom ostida (o'raladi, hech narsa
/// kesilmaydi).
class UrgentFacts extends StatelessWidget {
  const UrgentFacts({super.key, required this.request, required this.onOpen, this.opening, this.enabled = true});

  final UrgentRequest request;
  final ValueChanged<UrgentAttachment> onOpen;
  final UrgentAttachment? opening;
  final bool enabled;

  /// Konsultatsiya kanali: "Audio qo'ng'iroq", "Video" yoki "Chat".
  static String channelLabel(AppLocalizations l, UrgentRequest r) => switch (UrgentGlyphs.channelOf(r)) {
    UrgentChannels.audio => l.urgentReqAudioCall,
    UrgentChannels.chat => l.urgentChChat,
    _ => l.urgentChVideo,
  };

  /// Kapsula ostidagi qisqa qiymat: "Audio qo'ng'iroq · 30 daqiqa" (son va
  /// birligi bo'linmas bo'shliq bilan — tor ekranda alohida qatorga tushmaydi;
  /// butun qiymat sig'masa sahifa bo'laklarni ustma-ust qo'yadi —
  /// [urgentCapsuleSummary]).
  static String summary(AppLocalizations l, UrgentRequest r) => [
    channelLabel(l, r),
    if (r.meetingMinutes > 0) urgentKeep(l.urgentMinutesN(r.meetingMinutes)),
  ].join(urgentSummarySeparator);

  /// Guruhdagi advokatlar (ismi borlari).
  static List<String> panelNames(UrgentRequest r) => [
    for (final p in r.groupLawyers)
      if (p.name.isNotEmpty) p.name,
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = request;
    final names = UrgentLabels.isPanel(r) ? panelNames(r) : const <String>[];
    // Forma kartalaridagi nomlar bilan bir xil ("Jinoyat ishlari").
    final areas = [for (final d in r.directions) UrgentAreas.label(l, d)].join(', ');
    final files = [...r.files, ...r.voiceMessages];
    final muted = theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.35);

    Widget file(UrgentAttachment f, {required bool voice}) => UrgentFileRow(
      file: f,
      voice: voice,
      busy: UrgentFileRow.same(f, opening),
      onOpen: enabled && opening == null ? () => onOpen(f) : null,
    );

    final items = <Widget>[
      if (r.need.isNotEmpty)
        _Fact(
          label: l.urgentYourRequest,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(r.need, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
            ),
          ),
        ),
      if (areas.isNotEmpty) _Fact(label: l.urgentAreaRow, value: areas),
      _Fact(label: l.urgentChannel, value: channelLabel(l, r)),
      // Kartadagi holat qatori ko'rsatgan qo'ng'iroq (jonli, uchrashuvda tugagan) bu yerda takrorlanmaydi.
      if (r.callStatus.isNotEmpty && !UrgentStatusHead.showsCall(r))
        _Fact(label: l.callsTitle, value: UrgentLabels.callState(l, r.callStatus)),
      // So'ralgan soni — ismlar ro'yxati uni takrorlamasa (hammasi hali biriktirilmagan).
      if (r.serviceKind == UrgentKinds.secondGroup && r.lawyerCount > 0 && names.length < r.lawyerCount)
        _Fact(label: l.urgentLawyerCount, value: l.urgentLawyersN(r.lawyerCount)),
      if (names.isNotEmpty)
        _Fact(
          label: l.urgentCardLawyers,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final name in names)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      PersonAvatar(name: name, size: 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FitText(name, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      // Belgilangan uchrashuvdagi so'rovda vaqt kartadagi holat qatorida.
      if (r.scheduledAt != null && r.status != 'scheduled')
        _Fact(label: l.urgentReqMeetingAt, value: formatDateTime(r.scheduledAt)),
      if (r.meetingMinutes > 0) _Fact(label: l.urgentMeetingLen, value: l.urgentMinutesN(r.meetingMinutes)),
      if (files.isNotEmpty)
        _Fact(
          label: l.urgentAttachments,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final f in r.files) ...[const SizedBox(height: 4), file(f, voice: false)],
              for (final f in r.voiceMessages) ...[const SizedBox(height: 4), file(f, voice: true)],
            ],
          ),
        ),
      if (r.viaOperator) _Note(icon: AppIcons.support, text: l.urgentByOperator, style: muted),
      // Faol so'rovda: fayllar advokat bilan chatda yuboriladi (mijoz bu yerda yuklamaydi).
      if (!r.isFinal) _Note(icon: AppIcons.attach, text: l.urgentFilesInChat, style: muted),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items);
  }
}

/// "Nom — qiymat": nom (kulrang) ustida, qiymat ostida — to'liq kenglikda.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, this.value = '', this.child});

  final String label;
  final String value;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Eng uzun so'z ham sig'adi (tor ekran, katta matn — shrift biroz kichrayadi).
          FitText(label, style: theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          child ??
              FitText(value, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.35)),
        ],
      ),
    );
  }
}

/// Tinch izoh qatori: kichik fonsiz belgi va kulrang matn.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, required this.style});

  final IconData icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon: icon, size: 24, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: FitText(text, style: style)),
      ],
    ),
  );
}
