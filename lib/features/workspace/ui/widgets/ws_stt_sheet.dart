import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart' show formatVoiceDuration;
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/choice_pill.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/ws_stt_controller.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_stt_text.dart';

/// "Matnga o'girish" oynasi (MOBILE STT §6): yozuv tili — Avtomatik
/// (standart), O'zbekcha, Русский — va izoh "ruscha bo'lsa — Русский",
/// uzun yozuvlar haqida eslatma, "Matnga o'girish". So'rov oynaning o'zida
/// ketadi: internet yo'q va boshqa vaqtinchalik xatolar — oynada (qayta
/// bosish mumkin), 429 — oynada qolgan vaqt sanog'i (tugaguncha tugma
/// nofaol). Yuborilsa, audio emaslar bo'lsa yoki faylga kirib bo'lmasa
/// (403/404) — oyna natija bilan yopiladi (xabarni sahifa beradi).
///
/// Natija: null — yuborilmasdan yopildi.
Future<WsSttOutcome?> showWsSttSheet(BuildContext context, {required List<WorkspaceFile> files}) =>
    showActionSheet<WsSttOutcome>(context, builder: (_) => _WsSttSheet(files: files));

class _WsSttSheet extends ConsumerStatefulWidget {
  const _WsSttSheet({required this.files});

  final List<WorkspaceFile> files;

  @override
  ConsumerState<_WsSttSheet> createState() => _WsSttSheetState();
}

class _WsSttSheetState extends ConsumerState<_WsSttSheet> {
  WsSttLanguage _lang = WsSttLanguage.auto;
  bool _busy = false;
  Object? _error;
  DateTime? _limited;

  @override
  void initState() {
    super.initState();
    final until = ref.read(wsSttProvider).limitedUntil;
    if (until != null && until.isAfter(DateTime.now())) _limited = until;
    // Bitta faylni qayta so'rashda — avvalgi tili.
    if (widget.files.length == 1) {
      final prev = ref.read(wsSttProvider).of(widget.files.single)?.language;
      if (prev != null) _lang = prev;
    }
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await ref.read(wsSttProvider.notifier).request(widget.files, _lang);
    if (!mounted) return;
    final e = r.error;
    final closes =
        r.limitedUntil == null &&
        (e == null || (e is ApiError && (e.status == 403 || e.status == 404 || e.status == 415)));
    if (closes) {
      Navigator.of(context).pop(r);
      return;
    }
    setState(() {
      _busy = false;
      _error = e;
      _limited = r.limitedUntil;
    });
  }

  @override
  Widget build(BuildContext context) {
    final until = _limited;
    if (until == null) return _sheet(context, null);
    return CaseCountdown(
      until: until,
      onExpired: () {
        if (!mounted) return;
        ref.read(wsSttProvider.notifier).clearLimitIfPast();
        setState(() => _limited = null);
      },
      builder: (context, left) => _sheet(context, left),
    );
  }

  Widget _sheet(BuildContext context, Duration? left) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final count = widget.files.where((f) => f.transcribable).length;
    final waiting = left != null && left > Duration.zero;
    final e = _error;
    final error = waiting
        ? '${l.workspaceSttRateText} ${l.workspaceSttRateWait(formatVoiceDuration(left))}'
        : (e == null ? '' : (WsSttText.requestError(l, e) ?? errorText(context, e)));
    return ActionSheet(
      icon: AppIcons.duoChatText,
      title: l.workspaceSttConvert,
      lead: l.workspaceSttSheetLead(count),
      busy: _busy,
      error: error,
      confirmLabel: l.workspaceSttConvert,
      onConfirm: waiting || count == 0 ? null : () => unawaited(_send()),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(),
      children: [
        Semantics(
          header: true,
          child: Text(
            l.workspaceSttLangTitle,
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        ChoicePills<WsSttLanguage>(
          options: [
            ChoiceOption(value: WsSttLanguage.auto, label: l.workspaceSttLangAuto),
            ChoiceOption(value: WsSttLanguage.uz, label: l.workspaceSttLangUz),
            ChoiceOption(value: WsSttLanguage.ru, label: l.workspaceSttLangRu),
          ],
          value: _lang,
          onChanged: _busy ? null : (v) => setState(() => _lang = v),
        ),
        const SizedBox(height: 6),
        Text(
          l.workspaceSttLangRuHint,
          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
        ),
        const SizedBox(height: 14),
        StateBar(icon: AppIcons.hourglass, title: '', text: l.workspaceSttHint),
      ],
    );
  }
}
