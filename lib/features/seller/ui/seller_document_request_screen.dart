import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_final_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_editor_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_record_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_file_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_delivery_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_editor_panel.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_details.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_meeting_button.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

/// Advokat ishidagi hujjat so'rovi (`GET /lawyers/me/document-requests/
/// {recordId}`) — 2026-11-21 (advokat v3 "A") mijozning tasdiqlangan
/// buyurtma sahifasi naqshida, yuqoridan pastga:
///
/// 1. Hujjat nomi va "So'rov: …".
/// 2. Ish kartasi ([DocJobCard]): "ISH" va so'rov raqami (nusxalanadi), mijoz,
///    4 qadam (Yangi → Olindi → Tayyor → Yuborildi), holat qatori va amal:
///    olinmagan — "Ishni olish" (boshqa advokat oldi — izoh); yuborilgan —
///    tayyor fayl; muharrir yopiq — server sababi va "Qayta urinish"; chat.
/// 3. Asosiy amal — "Hujjatni topshirish" ([DocDeliveryCard]): shablon →
///    o'z DOCX → izoh bilan yuborish (olingan va navbatdan oldingi yozuvda).
/// 4. Kapsulalar: Mijoz ma'lumotlari, Mijoz bilan uchrashuv (15 daqiqa),
///    Muharrirdagi hujjat (ikkinchi yo'l — muharrirdagi faylni yuborish).
///
/// Sarlavhada "TH AI" (2026-11-23, web `DocumentRequestsInbox` —
/// `lawyer_document_request`; mijoz chati bo'lsa — shu chat bilan). Muharrir
/// kapsulasida "Muharrir manbasi" ([showEditorSourceSheet]).
///
/// Material dialog yo'q; holat bir marta. Olish/yakunlash hodisalarida o'zi
/// yangilanadi; pastga tortib yangilash. Mantiq (olish 409, qoralamani saqlab
/// yuborish, DOCX tekshiruvi, uchrashuvga qayta qo'shilish) o'zgarmagan.
///
/// Web: `DocumentEditorWorkspace.tsx`, `DocumentRequestsInbox.tsx` (`FulfillModal`).
class SellerDocumentRequestScreen extends ConsumerWidget {
  const SellerDocumentRequestScreen({super.key, required this.requestId, this.viaOrder = false});

  final String requestId;

  /// Buyurtma ichidan ochilgan ("Buyurtma hujjati"): rol siyosati "Hujjat
  /// so'rovlari" bo'limini yopgan bo'lsa ham ochiladi (yozuvni backend o'zi
  /// tekshiradi — 403 bo'lsa buyurtma sahifasi "veb-saytda" deydi).
  final bool viaOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final visible = viaOrder || visibleWorkSections(ref.watch(sessionProvider)).contains(WorkSection.documents);
    Widget body;
    LawyerDocRequest? loaded;
    if (!visible) {
      body = EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkNotAvailable);
    } else {
      final value = ref.watch(docRecordProvider(requestId));
      if (value.isLoading && !value.hasValue) {
        body = const CaseDetailSkeleton();
      } else if (value.hasError && !value.hasValue) {
        body = ErrorView(error: value.error, onRetry: () => ref.invalidate(docRecordProvider(requestId)));
      } else {
        body = _DocBody(request: loaded = value.requireValue);
      }
    }
    final r = loaded;
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.sellerWorkDocTitle, maxLines: 1)),
        actions: [
          if (r != null) WorkAiButton(route: aiRouteOf(context, r)),
          const HelpAction(),
        ],
      ),
      body: body,
    );
  }

  /// TH AI shu so'rov bilan: mijoz chati bo'lsa — `secure_chat` (web
  /// `copilotRoom`), nomi "raqam · hujjat turi", sahifa holati.
  static String aiRouteOf(BuildContext context, LawyerDocRequest r) {
    final doc = [r.requestedDocumentType, r.title, r.serviceName].firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final room = r.secureChatRoomId;
    return lawyerAiAboutRoute(
      pageId: 'lawyer_document_request',
      entityType: room.isEmpty ? '' : 'secure_chat',
      entityId: room,
      roomId: room,
      title: [r.requestWorkId, doc].where((s) => s.isNotEmpty).join(' · '),
      context: {
        'label': doc.isNotEmpty ? doc : AppLocalizations.of(context).sellerWorkDocTitle,
        'work_id': r.requestWorkId,
        'status': r.status,
      },
    );
  }
}

class _DocBody extends ConsumerStatefulWidget {
  const _DocBody({required this.request});

  final LawyerDocRequest request;

  @override
  ConsumerState<_DocBody> createState() => _DocBodyState();
}

class _DocBodyState extends ConsumerState<_DocBody> {
  /// Shu ekranda yuborilgan (yozuv yangilanguncha ham "yuborilgan").
  bool _delivered = false;
  DocFinalFile? _finalFile;
  bool _claiming = false;

  /// Ishni boshqa advokat oldi (409).
  bool _taken = false;

  Future<void> _refresh() async {
    try {
      await ref.read(docRecordProvider(widget.request.id).notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  void _onDelivered(DocFinalFile? file) => setState(() {
    _delivered = true;
    _finalFile = file;
  });

  /// Ishni olish (muharrir 409 bergan yo'l bilan); 409 — boshqa advokat oldi.
  Future<void> _claim(String url) async {
    if (_claiming) return;
    final l = AppLocalizations.of(context);
    setState(() => _claiming = true);
    try {
      await ref.read(docEditorProvider(widget.request.id).notifier).claim(url);
      if (mounted) showSnack(context, l.sellerWorkDocClaimedOk);
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.isConflict) {
        setState(() => _taken = true);
      } else {
        final msg = errorText(context, e, codes: workErrorCodes(l));
        showSnack(context, msg.isNotEmpty ? msg : l.sellerWorkDocClaimError);
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.request;
    final delivered = _delivered || r.status == 'completed';
    final finalFile = _finalFile ?? r.finalFile;
    final blocked = r.poolFlow && DocRules.blocked(r);
    // Muharrir ochiq (navbat oqimi, yopiq emas, yuborilmagan).
    final editing = r.poolFlow && !blocked && !delivered;
    final editor = editing ? ref.watch(docEditorProvider(r.id)) : null;
    final claimError = editor != null && !editor.hasValue ? editor.error : null;
    final needClaim = claimError is DocClaimNeeded;
    // O'z DOCX ni yuborish: olingan yozuv yoki navbatdan oldingi yozuv.
    final steps = !delivered && !blocked && !needClaim && (!r.poolFlow || r.status == 'claimed');
    final badge = r.poolFlow ? DocRules.badge(r, delivered: delivered) : '';
    final room = r.secureChatRoomId;
    final footer = <Widget>[
      if (delivered) ...[
        docJobStateBar(context, r, badge: badge, delivered: true),
        if (finalFile != null)
          CaseFileRow(
            name: finalFile.fileName.isNotEmpty ? finalFile.fileName : l.sellerWorkDocFinalFile,
            icon: AppIcons.documentDone,
            download: () => ref.read(docRecordProvider(r.id).notifier).download(finalFile.url),
          )
        else
          CaseNote(text: l.sellerWorkDocNoFinalYet),
      ] else if (blocked) ...[
        StateBar(
          icon: AppIcons.lock,
          title: l.sellerWorkDocBlockedTitle,
          text: r.editorBlockReason.isNotEmpty
              ? serverText(context, r.editorBlockReason)
              : l.sellerWorkDocBlockedFallback,
          tone: StateBarTone.neutral,
        ),
        if (r.systemEditorSupported == false) CaseNote(text: l.sellerWorkDocBlockedNoSystem),
        InlineAction(label: l.commonRetry, icon: AppIcons.refresh, chevron: false, onPressed: _refresh),
      ] else if (needClaim) ...[
        StateBar(icon: AppIcons.handshake, title: l.sellerWorkDocNeedClaimTitle, text: l.sellerWorkDocNeedClaimLead),
        if (_taken)
          StateBar(icon: AppIcons.info, title: '', text: l.sellerWorkDocClaimedByOther, tone: StateBarTone.neutral)
        else
          WideButton(
            label: l.sellerWorkDocClaim,
            icon: AppIcons.handshake,
            busy: _claiming,
            onPressed: _claiming ? null : () => _claim(claimError.claimUrl),
          ),
      ] else
        docJobStateBar(context, r, badge: badge),
      if (room.isNotEmpty && !needClaim && workChatsOpen(ref))
        WideButton(
          label: delivered ? l.sellerWorkViewChat : l.sellerWorkOpenChat,
          icon: AppIcons.chat,
          kind: WideButtonKind.tonal,
          onPressed: () => openWorkChat(context, room),
        ),
    ];
    final sections = <(String, Widget)>[
      (
        'title',
        CasePageTitle(
          title: DocJobView.title(context, r),
          subtitle: r.createdAt == null ? '' : l.sellerWorkV3RequestedAt(formatDateTime(r.createdAt)),
        ),
      ),
      ('card', DocJobCard(request: r, badge: badge, detail: true, footer: footer)),
      if (steps)
        ('steps', DocDeliveryCard(request: r, editorFileUrl: editor?.value?.fileUrl ?? '', onDelivered: _onDelivered)),
      (
        'details',
        InfoCapsule(
          icon: AppIcons.person,
          title: l.sellerWorkV3DocClientData,
          summary: DocJobDetails.summary(l, r),
          child: DocJobDetails(request: r, template: !steps),
        ),
      ),
      if (editing && !needClaim && r.meetingUrl.isNotEmpty)
        (
          'meeting',
          InfoCapsule(
            icon: AppIcons.video,
            title: l.sellerWorkV3DocMeeting,
            summary: l.sellerWorkDocMeetingHint,
            child: DocMeetingButton(request: r),
          ),
        ),
      if (editing && !needClaim)
        (
          'editor',
          InfoCapsule(
            icon: AppIcons.editNote,
            title: l.sellerWorkV3DocEditor,
            summary: switch (editor?.value?.configured) {
              true => l.sellerWorkV3DocEditorWeb,
              false => l.sellerWorkV3DocEditorDraft,
              null => '',
            },
            child: DocEditorPanel(recordId: r.id, onDelivered: _onDelivered),
          ),
        ),
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
        children: [
          for (var i = 0; i < sections.length; i++)
            KeyedSubtree(
              key: ValueKey(sections[i].$1),
              child: Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : (i == 1 ? 14 : (i == 2 ? 12 : 10))),
                child: FadeSlideIn(
                  delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
                  child: sections[i].$2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
