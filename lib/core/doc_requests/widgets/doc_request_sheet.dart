import 'dart:async';

import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';

import '../doc_request.dart';
import '../doc_request_errors.dart';
import '../doc_request_presets.dart';
import '../doc_requests_controller.dart';
import 'doc_preset_grid.dart';
import 'doc_sheet_success.dart';

/// Advokat mijozdan hujjat so'raydi (buyurtma sahifasi, "So'ralgan hujjatlar"
/// sahifasi). Muvaffaqiyat — yaratilgan so'rov; yopildi — null.
///
/// Pastdan oyna (Material dialog emas): "Qaysi hujjat kerak?" — tayyor nomlar
/// va "Boshqa hujjat" kartalari ([DocPresetGrid] — Tezkor advokat formasidagi
/// tasdiqlangan karta uslubi; "Boshqa hujjat" — o'z nomi, 120 belgigacha),
/// ixtiyoriy izoh (500 belgi), "So'rov yuborish". Shu mijozdan shu hujjat
/// allaqachon kutilayotgan bo'lsa — izoh va tugma "Yana so'rash". Nom va izohda
/// telefon, havola kabi kontaktlar bo'lsa — yuborilmaydi (nom backend
/// tekshiruvidan o'tmaydi — shu yerda tekshiriladi). So'rov ketayotganda oyna yopilmaydi; xato oynada,
/// yozilganlar saqlanadi. Yuborilgach — yashil belgi, 1,2 s dan keyin yopiladi.
Future<DocRequest?> showDocRequestSheet(
  BuildContext context, {
  required String clientUserId,
  required String clientName,
}) => showActionSheet<DocRequest>(
  context,
  enableDrag: false,
  builder: (_) => DocRequestSheet(clientUserId: clientUserId, clientName: clientName),
);

/// [showDocRequestSheet] oynasining tarkibi (testlar va ko'rinish uchun ochiq).
class DocRequestSheet extends ConsumerStatefulWidget {
  const DocRequestSheet({super.key, required this.clientUserId, required this.clientName});

  final String clientUserId;
  final String clientName;

  static const titleMax = 120;
  static const noteMax = 500;

  /// Muvaffaqiyat belgisi shuncha turib, oyna yopiladi.
  static const successHold = Duration(milliseconds: 1200);

  @override
  ConsumerState<DocRequestSheet> createState() => _DocRequestSheetState();
}

class _DocRequestSheetState extends ConsumerState<DocRequestSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  String? _choice;
  bool _busy = false;
  String _titleError = '';
  String _noteError = '';
  String _error = '';
  DocRequest? _done;
  Timer? _close;

  @override
  void dispose() {
    _close?.cancel();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Backendga ketadigan nom: tayyor nom — o'zbekcha, o'zi yozgani — o'zgarishsiz.
  String get _sendTitle {
    final c = _choice;
    if (c == null) return '';
    if (c == DocPresetGrid.other) return _title.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final preset = DocPreset.values.firstWhere((p) => p.name == c);
    return DocRequestPresets.canonical[preset]!;
  }

  /// Shu mijozdan shu nom bilan kutilayotgan so'rov bormi.
  bool _alreadyAsked(List<DocRequest> pending) {
    final t = _sendTitle;
    if (t.isEmpty) return false;
    final want = DocRequestPresets.match(t);
    final norm = t.toLowerCase();
    return pending.any(
      (r) => want != null ? DocRequestPresets.match(r.title) == want : r.title.trim().toLowerCase() == norm,
    );
  }

  void _pick(String v) {
    if (_busy) return;
    setState(() {
      _choice = v;
      _titleError = '';
      _error = '';
    });
  }

  Future<void> _send() async {
    if (_busy || _done != null) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).toString();
    final title = _sendTitle;
    final note = _note.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = l.docRequestsTitleRequired);
      return;
    }
    final titleContacts = chatContacts(title).isNotEmpty;
    final noteContacts = chatContacts(note).isNotEmpty;
    if (titleContacts || noteContacts) {
      setState(() {
        _titleError = titleContacts ? l.commonContactBlocked : '';
        _noteError = noteContacts ? l.commonContactBlocked : '';
        _error = '';
      });
      return;
    }
    setState(() {
      _busy = true;
      _titleError = '';
      _noteError = '';
      _error = '';
    });
    try {
      final r = await ref
          .read(outgoingDocRequestsProvider.notifier)
          .create(clientUserId: widget.clientUserId, title: title, message: note);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = r;
      });
      _close = Timer(motionDurationOf(context, DocRequestSheet.successHold), () {
        if (mounted) Navigator.of(context).pop(r);
      });
    } catch (e) {
      if (!mounted) return;
      final fields = fieldErrorsOf(e, lang);
      final own = docRequestErrorOf(l, e, op: DocRequestOp.create);
      setState(() {
        _busy = false;
        _titleError = own == null ? (fields['title'] ?? '') : '';
        _noteError = own == null ? (fields['message'] ?? '') : '';
        final quiet = _titleError.isNotEmpty || _noteError.isNotEmpty;
        _error = own ?? (quiet ? '' : (e is ApiError && e.isAborted ? '' : errorText(context, e)));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final done = _done;
    if (done != null) return DocSheetSuccess(title: l.docRequestsSent, lead: l.docRequestsSentLead);
    final pending = ref.watch(outgoingForClientProvider(widget.clientUserId)).value?.pending ?? const <DocRequest>[];
    final again = _alreadyAsked(pending);
    final name = widget.clientName.trim().isEmpty ? l.docRequestsClient : widget.clientName.trim();
    final other = _choice == DocPresetGrid.other;
    final motion = motionDurationOf(context, const Duration(milliseconds: 220));
    return ActionSheet(
      icon: AppIcons.duoDocument,
      title: l.docRequestsAskTitle,
      lead: l.docRequestsAskLead(name),
      busy: _busy,
      canPop: !_busy,
      error: _error,
      confirmLabel: again ? l.docRequestsAskAgain : l.docRequestsSend,
      onConfirm: _choice == null ? null : _send,
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        Text(l.docRequestsWhich, style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        DocPresetGrid(selected: _choice, onSelected: _pick, enabled: !_busy),
        if (!other && _titleError.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(_titleError, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
        ],
        MotionSize(
          duration: motion,
          child: other
              ? Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: AppTextField(
                    controller: _title,
                    enabled: !_busy,
                    autofocus: true,
                    // Ko'p qatorli: uzun nom ham, misol (yo'riqnoma) ham kesilmaydi. Hisoblagichsiz
                    // (izoh maydonidagidek) — 120 belgi chegarasi qoladi.
                    minLines: 1,
                    maxLines: 3,
                    inputFormatters: [LengthLimitingTextInputFormatter(DocRequestSheet.titleMax)],
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    label: l.docRequestsTitleLabel,
                    hint: l.docRequestsTitleHint,
                    errorText: _titleError.isEmpty ? null : _titleError,
                    onChanged: (_) {
                      if (_titleError.isNotEmpty || _error.isNotEmpty) {
                        setState(() {
                          _titleError = '';
                          _error = '';
                        });
                      } else {
                        setState(() {});
                      }
                    },
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        if (again) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.hourglass, size: 16, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.docRequestsAlreadyAsked,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        AppTextField(
          controller: _note,
          enabled: !_busy,
          minLines: 3,
          maxLines: 5,
          // Hisoblagichsiz (izoh qatori butun enni oladi — o'raladi, kesilmaydi); 500 belgi chegarasi qoladi.
          inputFormatters: [LengthLimitingTextInputFormatter(DocRequestSheet.noteMax)],
          textCapitalization: TextCapitalization.sentences,
          label: l.docRequestsNoteLabel,
          hint: l.docRequestsNoteHint,
          errorText: _noteError.isEmpty ? null : _noteError,
          onChanged: (_) {
            if (_noteError.isNotEmpty) setState(() => _noteError = '');
          },
        ),
        // "Ixtiyoriy…" — maydon ostida alohida (katta matnda ham to'liq o'raladi).
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Text(
            l.docRequestsNoteHelper,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
          ),
        ),
      ],
    );
  }
}
