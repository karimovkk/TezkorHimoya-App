import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';

/// Hujjat uchrashuvini backend rad etgan so'rovlar (2026-11-21, MOBILE §6:
/// tashqi advokat — 403 `external_seller_*`): so'rov id → rad javobi. Sessiya
/// davomida tugma o'rnida sababi turadi (qayta bosib bo'lmaydi); hisob
/// almashsa tozalanadi.
final docMeetingRefusalsProvider = NotifierProvider<DocMeetingRefusals, Map<String, ApiError>>(DocMeetingRefusals.new);

class DocMeetingRefusals extends Notifier<Map<String, ApiError>> {
  @override
  Map<String, ApiError> build() {
    ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    return const {};
  }

  void refuse(String requestId, ApiError e) {
    if (requestId.isEmpty) return;
    state = {...state, requestId: e};
  }
}

/// Tashqi advokat qoidasi bo'yicha rad (403 va `external_seller_*` kodi;
/// kod `detail.code` da yoki tepada).
bool isExternalSellerRefusal(Object? e) {
  if (e is! ApiError || e.status != 403) return false;
  final code = e.errorCode.trim().isNotEmpty ? e.errorCode.trim() : str(e.data['code']).trim();
  return code.startsWith('external_seller_');
}

/// Mijoz bilan 15 daqiqalik video uchrashuvni boshlash (`POST {meeting_url}`)
/// va qo'ng'iroq ekranini ochish. Shu ekranda boshlangan uchrashuv hali
/// ochiq bo'lsa, qayta bosilganda unga qo'shiladi (yangisi yaratilmaydi).
///
/// 2026-11-21 (advokat v3 "A"): to'liq enli och ko'k [WideButton] (nomi
/// kesilmaydi; boshlanayotganda belgi o'rnida aylana). Izoh ("15 daqiqalik
/// uchrashuv…") — kapsula qatorida. Uchrashuv mantig'i o'zgarmagan.
///
/// Tashqi advokat (2026-11-21, MOBILE §6): backend uchrashuvni 403
/// `external_seller_*` bilan rad etsa — sababi qisqa xabarda ([errorText])
/// va tugma sessiya davomida yashiriladi, o'rnida o'sha sabab
/// ([docMeetingRefusalsProvider]). Oldindan yashirilmaydi: hujjat
/// uchrashuvlari haqida hujjatda aniq qoida yo'q.
///
/// Web: `DocumentEditorWorkspace.tsx` (`startMeeting`, `rejoinMeeting`).
class DocMeetingButton extends ConsumerStatefulWidget {
  const DocMeetingButton({super.key, required this.request});

  final LawyerDocRequest request;

  @override
  ConsumerState<DocMeetingButton> createState() => _DocMeetingButtonState();
}

class _DocMeetingButtonState extends ConsumerState<DocMeetingButton> {
  bool _busy = false;

  /// Shu tugma ochgan uchrashuv (qo'ng'iroq davom etsa — "Qo'ng'iroqqa qaytish").
  String _callId = '';

  bool _inCall(ActiveCall? c) => c != null && _callId.isNotEmpty && c.session.sessionId == _callId;

  Future<void> _start() async {
    if (_busy) return;
    // Uchrashuv davom etmoqda (kichraytirilgan) — ekraniga qaytiladi.
    if (_inCall(ref.read(activeCallProvider))) {
      ref.read(activeCallProvider.notifier).showScreen();
      return;
    }
    final l = AppLocalizations.of(context);
    final r = widget.request;
    final title = r.clientName.isNotEmpty
        ? '${l.sellerWorkDocMeetingTitle} · ${r.clientName}'
        : l.sellerWorkDocMeetingTitle;
    setState(() => _busy = true);
    CallSession? session;
    try {
      session = await ref.read(docRecordProvider(r.id).notifier).openMeeting(title: title);
    } catch (e) {
      if (!mounted) return;
      // Tashqi advokat qoidasi: shu sessiyada tugma qaytmaydi.
      if (e is ApiError && isExternalSellerRefusal(e)) ref.read(docMeetingRefusalsProvider.notifier).refuse(r.id, e);
      final msg = errorText(context, e);
      showSnack(context, msg.isNotEmpty ? msg : l.sellerWorkDocMeetingError);
      return;
    } finally {
      // Aylana faqat uchrashuv ochilguncha (kichraytirilsa — qotib qolmaydi).
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (session == null || !session.canJoin) {
      showSnack(context, l.sellerWorkDocMeetingError);
      return;
    }
    final id = session.sessionId;
    setState(() => _callId = id);
    await openCall(ref, session);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final refusal = ref.watch(docMeetingRefusalsProvider.select((m) => m[widget.request.id]));
    final inCall = _inCall(ref.watch(activeCallProvider));
    if (refusal != null && !inCall) return _Refused(text: errorText(context, refusal));
    return WideButton(
      label: inCall ? l.callsBackToCall : l.sellerWorkDocStartMeeting,
      icon: AppIcons.videoFill,
      kind: WideButtonKind.tonal,
      busy: _busy,
      onPressed: _busy ? null : _start,
    );
  }
}

/// Tugma o'rnida: qulf belgisi va rad sababi (kulrang, tugma emas).
class _Refused extends StatelessWidget {
  const _Refused({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(AppIcons.lock, size: 18, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
