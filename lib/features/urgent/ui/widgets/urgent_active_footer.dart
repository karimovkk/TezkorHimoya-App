import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_actions_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_labels.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_glyphs.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_status_head.dart';

/// Faol so'rov kartasining pastki joyi qaysi.
enum UrgentFooterKind {
  /// Jonli qo'ng'iroq — "Uchrashuvga kirish".
  join,

  /// Advokat qidirilmoqda — jonli lupa va kutish vaqti.
  searching,

  /// Uchrashuv belgilangan — sana-vaqt va qancha qolgani.
  scheduled,

  /// Advokat olgan, xavfsiz chat ochiq — "Chatni ochish".
  chat,

  /// Pastki joy yo'q.
  none,
}

/// Faol so'rovning ish kartasidagi BITTA pastki joy (2026-11-21, v3) —
/// Tezkor advokat bosh sahifasidagi faol so'rov va "Mening so'rovlarim"da bir
/// xil ([kindOf]):
/// - jonli qo'ng'iroq — "Uchrashuvga kirish" (audio yoki video belgisi;
///   join-token olinayotganda — aylana; qo'ng'iroqdan qaytgach ro'yxat jim
///   yangilanadi);
/// - advokat qidirilmoqda — egasi tasdiqlagan jonli lupa va kutish vaqti
///   (so'rov sahifasidagi holat qatorining o'zi — [UrgentStatusHead] `brief`,
///   izohsiz); bosiladigan narsa yo'q — kutiladi;
/// - uchrashuv belgilangan — taqvim, sana-vaqt va qancha qolgani ("1 kun",
///   "22 soat", "15 daqiqa"; vaqt o'tgan bo'lsa — yo'q) — o'sha qator;
/// - advokat olgan va xavfsiz chat ochiq — "Chatni ochish" (chatdan kelingan
///   bo'lsa — unga qaytadi);
/// - qolganida — hech narsa ([of] null qaytaradi).
class UrgentActiveFooter extends StatelessWidget {
  const UrgentActiveFooter({super.key, required this.request});

  final UrgentRequest request;

  /// Pastki joy turi.
  static UrgentFooterKind kindOf(UrgentRequest r) {
    if (r.canJoinMeeting) return UrgentFooterKind.join;
    return switch (r.status) {
      'open_pool' => UrgentFooterKind.searching,
      'scheduled' when r.scheduledAt != null => UrgentFooterKind.scheduled,
      _ when r.secureChatRoomId.isNotEmpty && r.stage == UrgentStage.active => UrgentFooterKind.chat,
      _ => UrgentFooterKind.none,
    };
  }

  /// Kartaning pastki joyi; kerak bo'lmasa — null (karta pastida bo'sh joy qolmaydi).
  static Widget? of(UrgentRequest r) => kindOf(r) == UrgentFooterKind.none
      ? null
      : UrgentActiveFooter(key: ValueKey('urgent-footer-${r.id}'), request: r);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = request;
    return switch (kindOf(r)) {
      UrgentFooterKind.join => _JoinButton(request: r),
      // So'rov sahifasidagi holat qatorining o'zi (izohsiz): bitta vidjet, bitta vaqt.
      UrgentFooterKind.searching || UrgentFooterKind.scheduled => UrgentStatusHead(request: r, brief: true),
      UrgentFooterKind.chat => WideButton(
        label: l.urgentOpenChat,
        icon: AppIcons.chat,
        height: 46,
        onPressed: () => openRoute(context, Routes.clientChat(r.secureChatRoomId)),
      ),
      UrgentFooterKind.none => const SizedBox.shrink(),
    };
  }
}

/// "Uchrashuvga kirish": join-token olinadi va qo'ng'iroq ochiladi (so'rov
/// sahifasidagi bilan bir xil); olinayotganda — aylana, qaytgach ro'yxat jim
/// yangilanadi.
class _JoinButton extends ConsumerWidget {
  const _JoinButton({required this.request});

  final UrgentRequest request;

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final r = request;
    final title = [
      UrgentLabels.kind(l, r.serviceKind, r.serviceTitle),
      r.workId,
    ].where((s) => s.isNotEmpty).join(' · ');
    // O'sha qo'ng'iroqda allaqachon (kichraytirilgan) — ekraniga qaytiladi.
    if (r.callId.isNotEmpty && ref.read(activeCallProvider)?.session.sessionId == r.callId) {
      ref.read(activeCallProvider.notifier).showScreen();
      return;
    }
    try {
      final session = await ref.read(urgentActionsProvider(r.id).notifier).joinMeeting(r, title: title);
      if (session == null || !context.mounted) return;
      if (!session.canJoin) {
        showSnack(context, l.commonServerError);
        return;
      }
      // O'z express/YTH qo'ng'irog'i: navbatchi advokat javob bermasa ham
      // mijoz telefoni uni yopmaydi (backend boshqa advokatga o'tkazishi mumkin).
      await openCall(ref, r.joinsAsCaller ? session.copyWith(autoEnd: false) : session);
      if (!context.mounted) return;
      // Uchrashuvdan keyin yozuv odatda o'zgaradi.
      unawaited(ref.read(myUrgentRequestsProvider.notifier).reload());
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final busy = ref.watch(urgentActionsProvider(request.id).select((s) => !s.idle));
    return WideButton(
      label: l.urgentJoinMeeting,
      // Kanal — qadamlar bilan bir xil (shoshilinch/YTH — audio qo'ng'iroq).
      icon: UrgentGlyphs.channelOf(request) == UrgentChannels.audio ? AppIcons.callFill : AppIcons.videoFill,
      height: 46,
      busy: busy,
      onPressed: busy ? null : () => _join(context, ref),
    );
  }
}
