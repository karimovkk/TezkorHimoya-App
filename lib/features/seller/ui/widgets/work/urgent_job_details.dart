import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_player.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_player_view.dart';
import 'package:tezkor_himoya_app/core/widgets/quote_block.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_detail_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/client_phone_text.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// "So'rov tafsilotlari" kapsulasining ichi: mijoz so'rovi (iqtibos, uzun
/// bo'lsa "Batafsil"), yo'nalishlar, aloqa turi, uchrashuv vaqti va
/// davomiyligi, hudud, mijoz va telefoni (faqat yashirilgan ko'rinishda),
/// advokatlar guruhi, javob muddati, sana va biriktirilgan fayllar (Bearer
/// bilan yuklanadi); ovozli xabarlar — ilova ichida tinglanadi (2026-11-23:
/// pleer — o'ynatish, surish, tezlik; fayl Bearer bilan, faqat bosilganda).
/// Bo'sh qatorlar ko'rsatilmaydi.
class UrgentJobDetails extends ConsumerWidget {
  const UrgentJobDetails({super.key, required this.request});

  final AssignedUrgent request;

  /// Kapsula ostidagi qisqa qiymat: kanal va uchrashuv davomiyligi.
  static String summary(AppLocalizations l, AssignedUrgent r) => [
    UrgentJobView.channelLabel(l, r),
    if (r.meetingMinutes > 0) l.sellerWorkUrgentMinutes(r.meetingMinutes.round()),
  ].join(workSep);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final r = request;
    final notifier = ref.read(assignedUrgentDetailProvider(r.id).notifier);
    final done = UrgentRules.doneStatuses.contains(r.status);
    // Web: guruh ro'yxatida o'quvchining o'zi yashirilmaydi — belgilanadi ("(siz)").
    final me = ref.watch(sessionProvider).user?.id ?? '';
    final group = [
      for (final g in r.groupLawyers)
        if (g.name.trim().isNotEmpty)
          me.isNotEmpty && g.id == me ? l.sellerWorkUrgentPanelYou(g.name.trim()) : g.name.trim(),
    ].join(', ');
    final team = [
      if (r.lawyerCount > 0) l.sellerWorkUrgentLawyerCount(r.lawyerCount.round()),
      if (group.isNotEmpty) group,
    ].join(workSep);
    final files = r.files.isNotEmpty || r.voiceMessages.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuoteBlock(r.need.isNotEmpty ? r.need : l.sellerWorkUrgentNoNeed, label: l.sellerWorkV3ClientNeed),
        const SizedBox(height: 14),
        CaseFact(label: l.sellerWorkUrgentDirections, value: UrgentJobView.directionsOf(l, r)),
        CaseFact(label: l.sellerWorkV3Channel, value: UrgentJobView.channelLabel(l, r)),
        CaseFact(label: l.sellerWorkUrgentScheduledLabel, value: formatDateTime(r.scheduledAt)),
        CaseFact(
          label: l.sellerWorkV3MeetingLength,
          value: r.meetingMinutes > 0 ? l.sellerWorkUrgentMinutes(r.meetingMinutes.round()) : '',
        ),
        CaseFact(label: l.sellerWorkV3MeetingNote, value: r.meetingNote),
        // Backend kalitni beradi (`tashkent`) — xom kalit emas, nomi.
        CaseFact(label: l.sellerWorkFactRegion, value: regionLabelOf(l, r.region)),
        CaseFact(
          label: l.sellerWorkFactClient,
          value: r.clientName.isNotEmpty ? r.clientName : l.sellerWorkUrgentClientHidden,
        ),
        CaseFact(
          label: l.sellerWorkV3ClientPhone,
          value: ClientPhoneText.textOf(l, phone: r.clientPhone, gate: r.clientPhoneGate),
        ),
        CaseFact(label: l.sellerWorkUrgentPanel, value: team),
        CaseFact(label: l.sellerWorkUrgentOperator, value: r.operator?.name ?? ''),
        CaseFact(label: l.sellerWorkUrgentAssigned, value: r.assignedLawyer?.name ?? ''),
        // Javob muddati qatori faqat u o'tib ketganda ("Muddatida" — ortiqcha).
        if (!done && r.slaBreached)
          CaseFact(label: l.sellerWorkUrgentSla, value: l.sellerWorkUrgentSlaOver, danger: true),
        CaseFact(label: l.sellerWorkFactCreated, value: formatDateTime(r.createdAt)),
        if (files)
          CaseFact(
            label: l.sellerWorkUrgentAttachments,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final f in r.files) CaseFileRow(name: f.name, download: () => notifier.download(f)),
                for (final v in r.voiceMessages)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: VoiceNotePlayerView(
                      id: 'urgent:${r.id}:${v.id.isNotEmpty ? v.id : v.url}',
                      duration: v.durationSeconds > 0 ? Duration(seconds: v.durationSeconds.round()) : null,
                      load: v.url.isEmpty
                          ? null
                          : () async {
                              final file = await notifier.download(v);
                              if (file == null) throw StateError('voice is not on the API host');
                              return VoiceClip(
                                bytes: Uint8List.fromList(file.bytes),
                                hint: voiceHintOf(v.name.isNotEmpty ? v.name : file.fileName),
                                duration: v.durationSeconds > 0 ? Duration(seconds: v.durationSeconds.round()) : null,
                              );
                            },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "Natija" kapsulasining ichi: konsultatsiya xulosasi va keyingi qadam.
class UrgentJobResult extends StatelessWidget {
  const UrgentJobResult({super.key, required this.request});

  final AssignedUrgent request;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = request;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(r.resultSummary, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
        if (r.nextAction.isNotEmpty) ...[
          const SizedBox(height: 12),
          CaseFact(label: l.sellerWorkUrgentNextAction, value: r.nextAction),
        ],
      ],
    );
  }
}

/// "Jarayon tarixi" kapsulasining ichi: ish kartasidagi o'sha 4 qadam tik
/// joylashgan (o'tilgan — to'q, hozirgisi — ko'k, keyingisi — kulrang), har
/// birida vaqti (holat tarixidan): biriktirildi, belgilangan uchrashuv vaqti,
/// konsultatsiya boshlangani, yakunlangani. Bekor qilingan / muddati o'tgan
/// so'rov — biriktirilgan vaqt va yopilgan holat (sababi bilan).
class UrgentJobHistory extends StatelessWidget {
  const UrgentJobHistory({super.key, required this.request});

  final AssignedUrgent request;

  static const _node = 34.0;

  /// Kapsula ostidagi qisqa qiymat: oxirgi o'zgarish va vaqti.
  static String summary(AppLocalizations l, AssignedUrgent r) {
    final steps = [...r.history.where((h) => h.at != null)]..sort((a, b) => a.at!.compareTo(b.at!));
    if (steps.isNotEmpty) return '${WorkLabels.status(l, steps.last.to)}: ${formatDateTime(steps.last.at)}';
    if (r.createdAt != null) return l.sellerWorkV3CreatedAt(formatDateTime(r.createdAt));
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = request;
    final labels = UrgentJobView.labels(l);
    final glyphs = UrgentJobView.glyphs(r);
    final assigned = UrgentJobView.firstAt(r, const {'claimed'}) ?? r.createdAt;
    final step = UrgentJobView.step(r.status);
    if (step == 0) {
      final closedAt = UrgentJobView.closedAt(r);
      return VerticalSteps(
        nodeSize: _node,
        announce: false,
        current: 1,
        steps: [
          VerticalStep(title: labels[0], text: formatDateTime(assigned), image: glyphs[0]),
          VerticalStep(
            title: UrgentJobView.closedState(l, r),
            text: [formatDateTime(closedAt), r.cancelReason].where((s) => s.isNotEmpty).join(workSep),
            closed: r.status != 'expired',
            image: r.status == 'expired' ? UrgentJobView.glyphExpired : null,
          ),
        ],
      );
    }
    final scheduled = r.scheduledAt != null
        ? l.sellerWorkUrgentScheduledFor(formatDateTime(r.scheduledAt))
        : formatDateTime(UrgentJobView.firstAt(r, const {'scheduled'}));
    final meeting = UrgentJobView.firstAt(r, const {'in_progress', 'meeting_active'});
    final done = r.status == 'completed' ? (r.completedAt ?? UrgentJobView.firstAt(r, const {'completed'})) : null;
    return VerticalSteps(
      nodeSize: _node,
      announce: false,
      current: r.status == 'completed' ? 4 : step - 1,
      steps: [
        VerticalStep(title: labels[0], text: formatDateTime(assigned), image: glyphs[0]),
        VerticalStep(title: labels[1], text: scheduled, image: glyphs[1]),
        VerticalStep(title: labels[2], text: formatDateTime(meeting), image: glyphs[2]),
        VerticalStep(title: labels[3], text: formatDateTime(done), image: glyphs[3]),
      ],
    );
  }
}
