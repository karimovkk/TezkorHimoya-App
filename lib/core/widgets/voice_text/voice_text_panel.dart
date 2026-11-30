import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/app_language.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart' show TranscriptSegment;
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/voice_text/opus_caf_remux.dart' show OpusCafLimits;
import 'package:tezkor_himoya_app/core/voice_text/voice_lang.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_controller.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_engine.dart' show VoiceTextCaps;
import 'package:tezkor_himoya_app/core/voice_text/voice_text_failure.dart';
import 'package:tezkor_himoya_app/core/voice_text/voice_text_state.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/transcript/transcript_texts.dart' show transcriptClock;

import 'voice_text_lang_sheet.dart';

/// Ovozli xabar ostidagi "Matnga o'girish" (2026-11-21, 9-band): bosilsa —
/// til oynasi ([showVoiceTextLangSheet], har safar, oxirgi tanlov belgilangan),
/// keyin shu joyning o'zida: yuklanmoqda → (til modeli) → o'girilmoqda (tayyor
/// bo'laklar va skelet) → matn. Hammasi telefonda; ovoz internetga ketmaydi.
///
/// Matn — pufakcha matni uslubida, kontaktlar `•••` (nusxada ham); 12 qatordan
/// uzuni — "Ko'proq". Ostida "Telefonda o'girildi", til (qayta tanlash),
/// nusxa olish, yashirish va "Avtomatik matn — xatolar bo'lishi mumkin".
/// Xatolar — shu yerda, oynasiz, sabab va bitta-ikkita amal bilan.
///
/// Dvigatel yo'q (Android, iOS 26 dan eski, testlar) va [server] berilmagan —
/// hech narsa chizilmaydi.
/// [onBrand] — o'z (ko'k) pufakcha ichida: hamma rang oq.
/// [load] — ovozli xabarni Bearer bilan yuklaydi (faqat bosilganda).
/// [scope] — tanlangan til shu doirada eslab qolinadi (standart — [cacheKey]
/// ning oxirgi "/" gacha qismi, ya'ni suhbat).
/// [server] — o'zbekcha (lotin yoki kirill) va ruscha matnni Tezkor Himoya'dan
/// oladi (backend STT 2026-11-23, §4.6): berilsa panel dvigatelsiz telefonda
/// ham (Android, iOS 26 dan eski) chiziladi; inglizcha — telefon imkoniyatiga
/// qarab. Uzun xabar navbatga tushsa — "Navbatda" / "Matnga o'girilmoqda" va
/// izoh; ilova qayta ochilsa ish shu yerda davom etadi ([VoiceTextJob.resume]).
/// Vaqtli bo'laklar kelsa — har bo'lak oldida vaqti ("0:04").
class VoiceTextPanel extends ConsumerStatefulWidget {
  const VoiceTextPanel({
    super.key,
    required this.cacheKey,
    required this.load,
    this.onBrand = false,
    this.scope,
    this.server,
  });

  final String cacheKey;
  final Future<DownloadedFile> Function() load;
  final bool onBrand;
  final String? scope;
  final VoiceTextServer? server;

  /// [server] qaysi tillarni o'giradi.
  static const serverLangs = VoiceTextServer.langs;

  /// Shundan ko'p qatorli matn yig'ilgan holda ko'rsatiladi.
  static const collapsedLines = 12;

  @override
  ConsumerState<VoiceTextPanel> createState() => _VoiceTextPanelState();
}

class _VoiceTextPanelState extends ConsumerState<VoiceTextPanel> {
  bool _expanded = false;
  bool _overflows = false;

  /// Panel yozuvlari va belgilari tizim matni bilan kattalashadi, lekin ko'pi
  /// bilan 1,6 baravar (pufakcha tor — 320 pt da 250 pt; katta matnda so'z
  /// bo'linmasin). Matnning o'zi (o'girilgan nutq) — cheklovsiz.
  TextScaler _chrome = TextScaler.noScaling;
  TextScaler _content = TextScaler.noScaling;

  static const maxChromeScale = 1.6;

  double _icon(double base) => _chrome.scale(base).clamp(base, base * maxChromeScale);

  String get _scope {
    final explicit = widget.scope;
    if (explicit != null) return explicit;
    final key = widget.cacheKey;
    final cut = key.lastIndexOf('/');
    return cut > 0 ? key.substring(0, cut) : key;
  }

  VoiceTextJob get _job => ref.read(voiceTextJobProvider(widget.cacheKey).notifier);

  @override
  void initState() {
    super.initState();
    // Saqlangan ish (ilova qayta ochildi yoki chatga qaytildi) — davom etadi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final server = widget.server;
      if (mounted && server != null) _job.resume(server, widget.load);
    });
  }

  /// Til oynasi → tanlangan til bilan boshlash.
  Future<void> _choose() async {
    final VoiceTextCaps caps = ref.read(voiceTextCapsProvider).value ?? await ref.read(voiceTextCapsProvider.future);
    if (!mounted) return;
    final state = ref.read(voiceTextJobProvider(widget.cacheKey));
    final current = switch (state) {
      VoiceTextDone(:final result) => result.lang,
      VoiceTextFailed(:final lang) => lang,
      _ => null,
    };
    final server = widget.server;
    var app = VoiceLang.fromApp(AppLanguage.fromLocale(Localizations.localeOf(context)));
    // Kirill matnni faqat Tezkor Himoya beradi.
    if (server == null && app == VoiceLang.uzCyrl) app = VoiceLang.uz;
    final selected = current ?? ref.read(voiceTextLangMemoryProvider).preferred(_scope) ?? app;
    final lang = await showVoiceTextLangSheet(
      context,
      caps: caps,
      selected: selected,
      serverLangs: server == null ? const {} : VoiceTextPanel.serverLangs,
    );
    if (lang == null || !mounted) return;
    ref.read(voiceTextLangMemoryProvider.notifier).remember(_scope, lang);
    setState(() {
      _expanded = false;
      _overflows = false;
    });
    final viaServer = server != null && VoiceTextPanel.serverLangs.contains(lang);
    unawaited(_job.start(lang, widget.load, server: viaServer ? server : null));
  }

  Future<void> _openSettings() async {
    if (AppLockTrip.blocking) return;
    AppLockTrip.expectReturn();
    await ref.read(voiceTextEngineProvider).openSettings();
  }

  Future<void> _copy(String masked) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: masked));
    if (mounted) showSnack(context, l.voiceTextCopied);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(voiceTextVisibleProvider) && widget.server == null) return const SizedBox.shrink();
    final state = ref.watch(voiceTextJobProvider(widget.cacheKey));
    final p = _Palette.of(context, onBrand: widget.onBrand);
    _content = MediaQuery.textScalerOf(context);
    _chrome = _content.clamp(maxScaleFactor: maxChromeScale);
    final (key, child) = switch (state) {
      VoiceTextIdle() => ('idle', _idle(p)),
      VoiceTextQueued() => ('queued', _progressRow(p, AppLocalizations.of(context).voiceTextQueued, spinner: false)),
      VoiceTextFetching() => ('fetching', _progressRow(p, AppLocalizations.of(context).voiceTextLoadingAudio)),
      VoiceTextModel(:final lang, :final fraction) => ('model', _model(p, lang, fraction)),
      VoiceTextRunning(:final partial, :final fraction) => ('running', _running(p, partial, fraction)),
      VoiceTextServerWait(:final queued) => ('wait', _serverWait(p, queued: queued)),
      VoiceTextDone(:final result) => (result.hidden ? 'hidden' : 'done', _done(p, result)),
      VoiceTextFailed() => ('failed', _failed(p, state)),
    };
    final body = MediaQuery(
      key: ValueKey(key),
      data: MediaQuery.of(context).copyWith(textScaler: _chrome),
      child: child,
    );
    // "Harakatni kamaytirish": animatsiyasiz (0 ms AnimatedSize joylashuv paytida o'zini qayta belgilaydi).
    if (reduceMotionOf(context)) return body;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        layoutBuilder: (current, previous) =>
            Stack(alignment: AlignmentDirectional.topStart, children: [...previous, ?current]),
        child: body,
      ),
    );
  }

  // ---------------------------------------------------------------- holatlar

  Widget _idle(_Palette p) {
    final l = AppLocalizations.of(context);
    return _TapRow(icon: AppIcons.chatText, label: l.voiceTextAction, color: p.accent, onTap: _choose);
  }

  /// Aylana (yoki soat) + matn + ulush (o'ngda, matn bilan aralashmaydi) + "×".
  Widget _progressRow(_Palette p, String text, {bool spinner = true, double? fraction}) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: p.fg, fontWeight: FontWeight.w600);
    final mark = _icon(16);
    // Ulush va "×" — matn yonida, oxirida; matnning eng uzun so'zi ular bilan
    // sig'masa (tor ekran, katta matn) — keyingi qatorda.
    return _LeadTrail(
      lead: Padding(
        padding: const EdgeInsetsDirectional.only(start: 6, end: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: mark,
              child: spinner
                  ? CircularProgressIndicator(strokeWidth: 2, color: p.accent)
                  : Icon(AppIcons.schedule, size: mark, color: p.muted),
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(text, style: style)),
          ],
        ),
      ),
      trail: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (fraction != null)
            Text(
              l.voiceTextPercent((fraction * 100).round()),
              style: style?.copyWith(color: p.muted, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          IconButton(
            tooltip: l.commonCancel,
            onPressed: () => _job.cancel(),
            style: IconButton.styleFrom(foregroundColor: p.muted, minimumSize: const Size(48, 48)),
            icon: Icon(AppIcons.close, size: _icon(18)),
          ),
        ],
      ),
    );
  }

  Widget _model(_Palette p, VoiceLang lang, double? fraction) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _progressRow(p, l.voiceTextModel(lang.label(l)), fraction: fraction),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(value: fraction, minHeight: 2, color: p.accent, backgroundColor: p.track),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
          child: Text(l.voiceTextModelNote, style: theme.textTheme.labelSmall?.copyWith(color: p.muted)),
        ),
      ],
    );
  }

  Widget _running(_Palette p, String partial, double? fraction) {
    final l = AppLocalizations.of(context);
    final text = partial.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _progressRow(p, l.voiceTextRunning, fraction: fraction),
        if (text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: Text(maskContacts(text), style: _bodyStyle(p), textScaler: _content),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
          child: _SkeletonLines(onBrand: widget.onBrand),
        ),
      ],
    );
  }

  /// Tezkor Himoya navbatida: aylana, holat, "×" va uzun xabar izohi.
  Widget _serverWait(_Palette p, {required bool queued}) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Navbatda — soat (harakatsiz), o'girilmoqda — aylana.
        _progressRow(p, queued ? l.transcriptQueued : l.voiceTextRunning, spinner: !queued),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
          child: Text(l.voiceTextWaitNote, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: p.muted)),
        ),
      ],
    );
  }

  TextStyle? _bodyStyle(_Palette p) =>
      Theme.of(context).textTheme.bodyLarge?.copyWith(color: p.fg, fontSize: 15.5, height: 1.38);

  Widget _done(_Palette p, VoiceTextResult result) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (result.hidden) {
      return _TapRow(
        icon: AppIcons.chatText,
        label: l.voiceTextShow,
        color: p.accent,
        onTap: () => _job.setHidden(false),
      );
    }
    final masked = maskContacts(result.text);
    final small = theme.textTheme.labelSmall?.copyWith(color: p.muted);
    final byServer = result.source == VoiceTextSource.server;
    final body = _bodyStyle(p);
    final segments = result.segments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
          child: Semantics(
            label: byServer ? l.voiceTextA11yServer(masked) : l.voiceTextA11y(masked),
            excludeSemantics: true,
            child: _OverflowProbe(
              onOverflow: (v) {
                if (mounted && v != _overflows) setState(() => _overflows = v);
              },
              child: Text.rich(
                segments.isEmpty ? TextSpan(text: masked) : _segmentSpans(segments, p),
                style: body,
                textScaler: _content,
                maxLines: _expanded ? null : VoiceTextPanel.collapsedLines,
                overflow: _expanded ? TextOverflow.clip : TextOverflow.fade,
              ),
            ),
          ),
        ),
        if (_overflows && !_expanded)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _TapRow(label: l.voiceTextMore, color: p.accent, onTap: () => setState(() => _expanded = true)),
          ),
        if (result.lowConfidence) _lowConfidence(p),
        // Izoh: qayerda o'girilgani va avtomatik matn ekani.
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(byServer ? AppIcons.shieldCheck : AppIcons.lock, size: _icon(13), color: p.muted),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${byServer ? l.voiceTextByServer : l.voiceTextOnDevice} · ${l.voiceTextAutoNote}',
                  style: small,
                ),
              ),
            ],
          ),
        ),
        // Amallar: til (chapda), nusxa va yashirish (o'ngda); joy bo'lmasa — keyingi qatorda.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _LangChip(label: result.lang.label(l), color: p.accent, hint: l.voiceTextChangeLang, onTap: _choose),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.voiceTextCopy,
                  onPressed: () => _copy(masked),
                  style: IconButton.styleFrom(foregroundColor: p.accent, minimumSize: const Size(48, 48)),
                  icon: Icon(AppIcons.copy, size: _icon(18)),
                ),
                IconButton(
                  tooltip: l.voiceTextHide,
                  onPressed: () => _job.setHidden(true),
                  style: IconButton.styleFrom(foregroundColor: p.accent, minimumSize: const Size(48, 48)),
                  icon: Icon(AppIcons.collapse, size: _icon(18)),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// Vaqtli bo'laklar: har biri yangi qatordan, oldida kulrang vaqt ("0:04").
  TextSpan _segmentSpans(List<TranscriptSegment> segments, _Palette p) {
    final time = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: p.muted, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]);
    return TextSpan(
      children: [
        for (final (i, s) in segments.indexed) ...[
          if (i > 0) const TextSpan(text: '\n'),
          TextSpan(text: '${transcriptClock(s.start)}  ', style: time),
          TextSpan(text: maskContacts(s.text)),
        ],
      ],
    );
  }

  Widget _lowConfidence(_Palette p) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.info, size: _icon(16), color: p.fg),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l.voiceTextLowConfidence,
                  style: theme.textTheme.bodySmall?.copyWith(color: p.fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          _TapRow(label: l.voiceTextChangeLang, color: p.accent, onTap: _choose),
        ],
      ),
    );
  }

  Widget _failed(_Palette p, VoiceTextFailed state) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final f = state.failure;
    final message = switch (f) {
      VoiceTextFailure.unsupportedLanguage => state.lang == VoiceLang.uz ? l.voiceTextErrUzbek : l.voiceTextErrLang,
      VoiceTextFailure.needsSetup => l.voiceTextErrSetup(state.lang.label(l)),
      VoiceTextFailure.modelDownload => l.voiceTextErrModelOffline,
      VoiceTextFailure.format => l.voiceTextErrFormat,
      VoiceTextFailure.empty => l.voiceTextErrEmpty,
      VoiceTextFailure.tooLong => l.voiceTextErrTooLong(OpusCafLimits.maxSeconds ~/ 60),
      VoiceTextFailure.permission => l.voiceTextErrPermission,
      VoiceTextFailure.dictationOff => l.voiceTextErrDictationOff,
      VoiceTextFailure.busy => l.voiceTextErrBusy,
      VoiceTextFailure.download => _downloadError(state.error),
      VoiceTextFailure.notParticipant => l.voiceTextErrNotParticipant,
      VoiceTextFailure.rateLimited => l.voiceTextErrRateLimited,
      VoiceTextFailure.sttUnavailable => l.voiceTextErrSttUnavailable,
      VoiceTextFailure.sttUnreadable => l.transcriptErrUnreadable,
      VoiceTextFailure.sttTooLong => l.transcriptErrTooLong,
      VoiceTextFailure.sttMissing => l.transcriptErrMissing,
      VoiceTextFailure.sttStale => l.transcriptErrStale,
      VoiceTextFailure.sttBusy => l.transcriptErrBusy,
      VoiceTextFailure.voiceTooLong => l.voiceTextErrTooLong(_maxMinutes(state.error)),
      VoiceTextFailure.notFound => l.voiceTextErrNotFound,
      VoiceTextFailure.langRejected => l.voiceTextErrLangRejected,
      VoiceTextFailure.failed || VoiceTextFailure.unavailable || VoiceTextFailure.cancelled => l.voiceTextErrFailed,
    };
    // Sozlash bilan bog'liqlari va kutish — "ma'lumot" belgisi; qolganlari — xato.
    final info = switch (f) {
      VoiceTextFailure.unsupportedLanguage ||
      VoiceTextFailure.needsSetup ||
      VoiceTextFailure.permission ||
      VoiceTextFailure.dictationOff ||
      VoiceTextFailure.empty ||
      VoiceTextFailure.tooLong ||
      VoiceTextFailure.notParticipant ||
      VoiceTextFailure.rateLimited ||
      VoiceTextFailure.sttUnavailable ||
      VoiceTextFailure.sttBusy ||
      VoiceTextFailure.voiceTooLong ||
      VoiceTextFailure.notFound ||
      VoiceTextFailure.langRejected => true,
      _ => false,
    };
    final retry = _TapRow(label: l.commonRetry, color: p.accent, onTap: () => _job.retry());
    final change = _TapRow(label: l.voiceTextChangeLang, color: p.accent, onTap: _choose);
    final settings = _TapRow(label: l.voiceTextOpenSettings, color: p.accent, onTap: _openSettings);
    final retryAt = state.retryAt;
    final actions = switch (f) {
      VoiceTextFailure.unsupportedLanguage || VoiceTextFailure.empty || VoiceTextFailure.langRejected => [change],
      VoiceTextFailure.needsSetup => [settings, change],
      VoiceTextFailure.permission || VoiceTextFailure.dictationOff => [settings],
      VoiceTextFailure.format ||
      VoiceTextFailure.tooLong ||
      VoiceTextFailure.notParticipant ||
      VoiceTextFailure.voiceTooLong ||
      VoiceTextFailure.notFound => <Widget>[],
      VoiceTextFailure.rateLimited when retryAt != null => [
        _RetryAfter(until: retryAt, color: p.accent, muted: p.muted, onTap: () => _job.retry()),
      ],
      _ => [retry],
    };
    final iconColor = info ? p.fg : p.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _LeadTrail(
          centerTrail: false,
          lead: Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, end: 4, top: 13, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(info ? AppIcons.info : AppIcons.error, size: _icon(16), color: iconColor),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(color: p.fg, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          trail: IconButton(
            tooltip: l.commonClose,
            onPressed: () => _job.reset(),
            style: IconButton.styleFrom(foregroundColor: p.muted, minimumSize: const Size(48, 48)),
            icon: Icon(AppIcons.close, size: _icon(18)),
          ),
        ),
        if (actions.isNotEmpty) Wrap(children: actions),
      ],
    );
  }

  /// 413 `voice_too_long`: chegara daqiqada (`max_duration_seconds`, bo'lmasa 5).
  static int _maxMinutes(Object? error) {
    final d = error is ApiError ? dict(error.data['detail']) : const <String, dynamic>{};
    final sec = intOf(d['max_duration_seconds'] ?? (error is ApiError ? error.data['max_duration_seconds'] : null));
    return sec > 0 ? (sec / 60).ceil() : 5;
  }

  String _downloadError(Object? error) {
    final text = errorText(context, error);
    return text.isEmpty ? AppLocalizations.of(context).voiceTextErrFailed : text;
  }
}

/// [lead] (matn) va [trail] ("×", ulush) bir qatorda — [trail] oxirida; [lead]
/// dagi eng uzun so'z [trail] yonida sig'masa (tor ekran, katta matn) —
/// [trail] keyingi qatorga, oxiriga tushadi. Shunda so'z o'rtasidan
/// bo'linmaydi va joy behuda ketmaydi. `LayoutBuilder` emas — pufakcha
/// `IntrinsicWidth` ichida.
class _LeadTrail extends MultiChildRenderObjectWidget {
  _LeadTrail({required Widget lead, required Widget trail, this.centerTrail = true}) : super(children: [lead, trail]);

  /// Bir qatorda bo'lsa: [trail] o'rtada (aks holda — tepada).
  final bool centerTrail;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLeadTrail(Directionality.of(context), centerTrail);

  @override
  void updateRenderObject(BuildContext context, _RenderLeadTrail renderObject) => renderObject
    ..direction = Directionality.of(context)
    ..centerTrail = centerTrail;
}

class _LeadTrailData extends ContainerBoxParentData<RenderBox> {}

class _RenderLeadTrail extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _LeadTrailData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _LeadTrailData> {
  _RenderLeadTrail(this._direction, this._centerTrail);

  TextDirection _direction;
  set direction(TextDirection v) {
    if (v == _direction) return;
    _direction = v;
    markNeedsLayout();
  }

  bool _centerTrail;
  set centerTrail(bool v) {
    if (v == _centerTrail) return;
    _centerTrail = v;
    markNeedsLayout();
  }

  RenderBox get _lead => firstChild!;
  RenderBox get _trail => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _LeadTrailData) child.parentData = _LeadTrailData();
  }

  double get _trailWidth => _trail.getMaxIntrinsicWidth(double.infinity);

  /// Bir qatorda sig'adimi: eng uzun so'z + [trail].
  bool _inline(double width) => !width.isFinite || _lead.getMinIntrinsicWidth(double.infinity) + _trailWidth <= width;

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(_lead.getMinIntrinsicWidth(height), _trail.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) => _lead.getMaxIntrinsicWidth(height) + _trailWidth;

  double _height(double width, double Function(RenderBox box, double width) of) {
    if (_inline(width)) {
      return math.max(of(_lead, math.max(0, width - _trailWidth)), of(_trail, _trailWidth));
    }
    return of(_lead, width) + of(_trail, width);
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height(width, (b, w) => b.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) => _height(width, (b, w) => b.getMaxIntrinsicHeight(w));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    if (_inline(width)) {
      final trail = _trail.getDryLayout(BoxConstraints(maxWidth: _trailWidth));
      final lead = _lead.getDryLayout(BoxConstraints(maxWidth: width.isFinite ? width - trail.width : double.infinity));
      return constraints.constrain(
        Size(width.isFinite ? width : lead.width + trail.width, math.max(lead.height, trail.height)),
      );
    }
    final lead = _lead.getDryLayout(BoxConstraints(maxWidth: width));
    final trail = _trail.getDryLayout(BoxConstraints(maxWidth: width));
    return constraints.constrain(Size(width, lead.height + trail.height));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final lead = _lead.parentData! as _LeadTrailData;
    final trail = _trail.parentData! as _LeadTrailData;
    final rtl = _direction == TextDirection.rtl;
    if (_inline(width)) {
      _trail.layout(BoxConstraints(maxWidth: _trailWidth), parentUsesSize: true);
      final room = width.isFinite ? width - _trail.size.width : double.infinity;
      _lead.layout(BoxConstraints(maxWidth: room), parentUsesSize: true);
      final w = width.isFinite ? width : _lead.size.width + _trail.size.width;
      final h = math.max(_lead.size.height, _trail.size.height);
      size = constraints.constrain(Size(w, h));
      final leadY = _centerTrail ? (h - _lead.size.height) / 2 : 0.0;
      final trailY = _centerTrail ? (h - _trail.size.height) / 2 : 0.0;
      lead.offset = Offset(rtl ? size.width - _lead.size.width : 0, leadY);
      trail.offset = Offset(rtl ? 0 : size.width - _trail.size.width, trailY);
      return;
    }
    _lead.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
    _trail.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
    size = constraints.constrain(Size(width, _lead.size.height + _trail.size.height));
    lead.offset = Offset(rtl ? size.width - _lead.size.width : 0, 0);
    trail.offset = Offset(rtl ? 0 : size.width - _trail.size.width, _lead.size.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Belgi o'lchami tizim matni bilan birga kattalashadi (ko'pi bilan 1,6 baravar).
double _glyph(BuildContext context, double base) =>
    MediaQuery.textScalerOf(context).scale(base).clamp(base, base * 1.6);

/// Ranglar: oddiy (oq/kulrang) pufakda — brend ko'ki; o'z (ko'k) pufakda — oq.
class _Palette {
  const _Palette({
    required this.fg,
    required this.muted,
    required this.accent,
    required this.error,
    required this.track,
  });

  factory _Palette.of(BuildContext context, {required bool onBrand}) {
    final cs = Theme.of(context).colorScheme;
    if (onBrand) {
      final white = cs.onPrimary;
      return _Palette(
        fg: white,
        muted: white.withValues(alpha: 0.78),
        accent: white,
        // Ko'k fonda qizil o'qilmaydi — xato ham oq (belgisi bilan).
        error: white,
        track: white.withValues(alpha: 0.25),
      );
    }
    return _Palette(
      fg: cs.onSurface,
      muted: cs.onSurfaceVariant,
      accent: cs.primary,
      error: cs.error,
      track: cs.primary.withValues(alpha: 0.15),
    );
  }

  final Color fg;
  final Color muted;
  final Color accent;
  final Color error;
  final Color track;
}

/// Belgi (ixtiyoriy) va matnli bosiladigan qator — kamida 48 pt; nomi
/// kesilmaydi (sig'masa o'raladi).
class _TapRow extends StatelessWidget {
  const _TapRow({required this.label, required this.color, required this.onTap, this.icon});

  final String label;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: _glyph(context, 18), color: color), const SizedBox(width: 8)],
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 429 dan keyin: "Qayta urinish · 0:42" — sanoq tugaguncha nofaol (kulrang),
/// keyin oddiy "Qayta urinish". Soat soniyada bir marta, faqat sanoq davomida
/// (tugagach to'xtaydi — tinch turganda kadr yo'q).
class _RetryAfter extends ConsumerStatefulWidget {
  const _RetryAfter({required this.until, required this.color, required this.muted, required this.onTap});

  final DateTime until;
  final Color color;
  final Color muted;
  final VoidCallback onTap;

  @override
  ConsumerState<_RetryAfter> createState() => _RetryAfterState();
}

class _RetryAfterState extends ConsumerState<_RetryAfter> {
  Timer? _tick;

  int get _left {
    final ms = widget.until.difference(ref.read(voiceTextClockProvider)()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_RetryAfter old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _sync();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _sync() {
    if (_left <= 0) {
      _tick?.cancel();
      _tick = null;
      return;
    }
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_left <= 0) {
        _tick?.cancel();
        _tick = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = _left;
    if (left <= 0) return _TapRow(label: l.commonRetry, color: widget.color, onTap: widget.onTap);
    final time = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
    return Semantics(
      button: true,
      enabled: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Text(
            l.voiceTextRetryIn(time),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: widget.muted,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// Til: "Ruscha ▾" — bosilsa til oynasi (qayta o'girish).
class _LangChip extends StatelessWidget {
  const _LangChip({required this.label, required this.color, required this.hint, required this.onTap});

  final String label;
  final Color color;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      hint: hint,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Uzun nom ("Узбекский (кириллица)") tor pufakda keyingi qatorga o'tadi.
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(AppIcons.expand, size: _glyph(context, 14), color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kutilayotgan matn o'rnida ikki qator skelet (100 % va 64 %). O'z (ko'k)
/// pufakda — oqish (umumiy to'lqin soati o'sha).
class _SkeletonLines extends StatelessWidget {
  const _SkeletonLines({required this.onBrand});

  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final lines = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: const [
        Skeleton(height: 12, radius: 6),
        SizedBox(height: 8),
        FractionallySizedBox(widthFactor: 0.64, child: Skeleton(height: 12, radius: 6)),
      ],
    );
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    if (!onBrand) {
      if (theme.brightness != Brightness.dark) return lines;
      // Qorong'i temada pufakcha foni skelet rangi bilan bir xil — bir pog'ona ochroq.
      return Theme(
        data: theme.copyWith(
          colorScheme: cs.copyWith(
            surfaceContainerHigh: cs.surfaceContainerHighest,
            surfaceContainerHighest: Color.lerp(cs.surfaceContainerHighest, cs.onSurface, 0.14),
          ),
        ),
        child: lines,
      );
    }
    final white = cs.onPrimary;
    return Theme(
      data: theme.copyWith(
        colorScheme: cs.copyWith(
          surfaceContainer: white.withValues(alpha: 0.22),
          surfaceContainerHigh: white.withValues(alpha: 0.22),
          surfaceContainerLowest: white.withValues(alpha: 0.42),
          surfaceContainerHighest: white.withValues(alpha: 0.42),
        ),
      ),
      child: lines,
    );
  }
}

/// Matn [VoiceTextPanel.collapsedLines] dan oshdimi — joylashuvdan keyin
/// bildiradi (`LayoutBuilder` emas: pufakcha `IntrinsicWidth` ichida).
class _OverflowProbe extends SingleChildRenderObjectWidget {
  const _OverflowProbe({required this.onOverflow, required Widget super.child});

  final ValueChanged<bool> onOverflow;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOverflowProbe(onOverflow);

  @override
  void updateRenderObject(BuildContext context, _RenderOverflowProbe renderObject) =>
      renderObject.onOverflow = onOverflow;
}

class _RenderOverflowProbe extends RenderProxyBox {
  _RenderOverflowProbe(this.onOverflow);

  ValueChanged<bool> onOverflow;
  bool? _last;

  @override
  void performLayout() {
    super.performLayout();
    final c = child;
    final over = c is RenderParagraph && c.didExceedMaxLines;
    if (over == _last) return;
    _last = over;
    SchedulerBinding.instance.addPostFrameCallback((_) => onOverflow(over));
  }
}
