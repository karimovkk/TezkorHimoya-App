import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart' show DownloadedFile;
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart';
import 'package:tezkor_himoya_app/core/transcripts/transcript_jobs.dart' show transcriptClockProvider;
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'transcript_lang_sheet.dart';
import 'transcript_texts.dart';

/// "Qo'ng'iroq matni" sahifasini ildiz navigatorida ochadi (pastki menyusiz,
/// ochilgan joyga qaytadi). [subtitle] — "Audio qo'ng'iroq · 14:05" kabi
/// izoh ('' — yo'q).
Future<void> openCallTranscript(
  BuildContext context, {
  required String roomId,
  required String callId,
  String subtitle = '',
}) {
  final nav = rootNavigatorKey.currentState ?? Navigator.of(context, rootNavigator: true);
  return nav.push<void>(
    MaterialPageRoute(
      settings: const RouteSettings(name: CallTranscriptScreen.routeName),
      builder: (_) => CallTranscriptScreen(roomId: roomId, callId: callId, subtitle: subtitle),
    ),
  );
}

/// Qo'ng'iroq yozuvining matni (backend STT 2026-11-23, §4.5, §6 "Transcript
/// viewer"): faqat advokat va yurist ochadi; mijozga ko'rsatilmaydi (403 —
/// tushunarli matn).
///
/// Holatlar: yuklanmoqda (skelet) → hali so'ralmagan ("Matnga o'girish" →
/// til oynasi) → navbatda / o'girilmoqda (uzun yozuv izohi; ilovani yopsa
/// ham bo'ladi) → tayyor (vaqtli bo'laklar yoki matn, belgilab nusxa olish,
/// "Nusxa olish", ".txt" ulashish, "Avtomatik matn") yoki xato (sababi va
/// "Qayta urinish"; 429 — sanoq). 409 — yozuv hali davom etmoqda yoki u
/// faqat telefonda: sababi va "Qayta tekshirish".
class CallTranscriptScreen extends ConsumerWidget {
  const CallTranscriptScreen({super.key, required this.roomId, required this.callId, this.subtitle = ''});

  static const routeName = 'call-transcript';

  final String roomId;
  final String callId;
  final String subtitle;

  CallTranscriptRef get _ref => (roomId: roomId, callId: callId);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(callTranscriptProvider(_ref));
    final ctrl = ref.read(callTranscriptProvider(_ref).notifier);
    final t = state.transcript;
    final Widget body;
    if (!state.loaded && !state.waiting) {
      body = const _Skeleton();
    } else if (state.block case final block?) {
      body = _BlockView(block: block, onRecheck: ctrl.refresh);
    } else if (t.ready) {
      body = _ReadyView(
        transcript: t,
        subtitle: subtitle,
        onCopy: () => _copy(context, t),
        onShare: () => _share(context, t),
      );
    } else if (state.waiting) {
      body = _WaitingView(queued: t.status == TranscriptStatus.queued && !state.sending, subtitle: subtitle);
    } else if (state.loadError != null && state.error == null && t.status == TranscriptStatus.notRequested) {
      // Holatni o'qib bo'lmadi (internet va h.k.) — sababi va "Qayta urinish".
      body = ErrorView(error: state.loadError, onRetry: () => unawaited(ctrl.refresh()));
    } else {
      body = _StartView(state: state, subtitle: subtitle, onStart: () => _start(context, ref, state));
    }
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FitText(
          l.transcriptCallTitle,
          style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
          minScale: 0.6,
        ),
      ),
      body: RefreshIndicator.adaptive(onRefresh: ctrl.refresh, child: body),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref, CallTranscriptState state) async {
    final ctrl = ref.read(callTranscriptProvider(_ref).notifier);
    // Yiqilgan ishni qayta urinish — o'sha til bilan, oynasiz.
    if (state.transcript.failed) {
      unawaited(ctrl.request(state.lang));
      return;
    }
    final lang = await showCallTranscriptLangSheet(context, selected: state.lang);
    if (lang == null) return;
    unawaited(ctrl.request(lang));
  }

  static Future<void> _copy(BuildContext context, Transcript t) async {
    final l = AppLocalizations.of(context);
    // Kontaktlar yashiriladi (ovozli xabar paneli kabi — platforma qoidasi).
    await Clipboard.setData(ClipboardData(text: maskContacts(t.text)));
    if (context.mounted) showSnack(context, l.transcriptCopied);
  }

  /// `.txt` — telefonda yasaladi va tizimning ulashish oynasi bilan beriladi.
  Future<void> _share(BuildContext context, Transcript t) async {
    if (AppLockTrip.blocking) return;
    final l = AppLocalizations.of(context);
    final at = t.completedAt?.toLocal() ?? DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final day = '${at.year}-${two(at.month)}-${two(at.day)}';
    final text = transcriptPlainText(
      t,
      title: l.transcriptCallTitle,
      subtitle: subtitle,
      note: l.transcriptMachineNote,
    );
    await FileOpener.share(
      DownloadedFile(bytes: utf8.encode(text), fileName: 'qongiroq-matni-$day.txt', contentType: 'text/plain'),
      fallbackName: 'qongiroq-matni.txt',
    );
  }
}

/// `.txt` mazmuni: sarlavha, izoh, "Avtomatik matn" va bo'laklar ("[0:04] …") yoki matn.
String transcriptPlainText(Transcript t, {required String title, String subtitle = '', String note = ''}) {
  final b = StringBuffer(title);
  if (subtitle.isNotEmpty) b.write('\n$subtitle');
  if (note.isNotEmpty) b.write('\n$note');
  b.write('\n\n');
  // Telefon, e-pochta va havolalar yashiriladi (ovozli xabar matni kabi).
  if (t.segments.isEmpty) {
    b.write(maskContacts(t.text));
  } else {
    b.write(t.segments.map((s) => '[${transcriptClock(s.start)}] ${maskContacts(s.text)}').join('\n'));
  }
  b.write('\n');
  return b.toString();
}

/// Sahifa o'rtasidagi belgi, sarlavha, matn va amal (holatlar uchun umumiy).
class _Panel extends StatelessWidget {
  const _Panel({required this.icon, required this.title, this.text, this.note, this.action, this.top});

  final IconData icon;
  final String title;
  final String? text;
  final String? note;
  final Widget? action;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 24, 16, 24 + bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight - 48 - bottom),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?top,
              Center(child: IconBadge(icon: icon, size: 72)),
              const SizedBox(height: 16),
              // Tor ekran va katta matnda uzun so'z bo'linmaydi — shrift kichrayadi.
              FitText(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                minScale: 0.6,
              ),
              if (text case final t?) ...[
                const SizedBox(height: 8),
                Text(
                  t,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurface),
                ),
              ],
              if (note case final n?) ...[
                const SizedBox(height: 10),
                Text(
                  n,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
              if (action case final a?) ...[const SizedBox(height: 22), a],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hali so'ralmagan yoki yiqilgan: tushuntirish va bitta asosiy tugma.
class _StartView extends ConsumerWidget {
  const _StartView({required this.state, required this.subtitle, required this.onStart});

  final CallTranscriptState state;
  final String subtitle;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final t = state.transcript;
    final failed = t.failed;
    final error = state.error;
    final retryAt = state.retryAt;
    final String? problem = failed
        ? transcriptFailureText(l, TranscriptFailure.of(t.errorCode))
        : error == null
        ? null
        : errorText(context, error);
    return _Panel(
      icon: failed ? AppIcons.duoWarning : AppIcons.duoChatText,
      title: failed ? l.transcriptFailedTitle : l.transcriptCallIntroTitle,
      text: failed ? (problem == l.transcriptErrFailed ? null : problem) : l.transcriptCallIntroText,
      note: l.transcriptLongNote,
      top: subtitle.isEmpty ? null : _Subtitle(subtitle),
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!failed && problem != null && problem.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                problem,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.error, fontWeight: FontWeight.w600),
              ),
            ),
          if (retryAt != null)
            _CountdownButton(until: retryAt, onTap: onStart)
          else
            AppButton(
              label: failed || error != null ? l.commonRetry : l.transcriptCallAction,
              loading: state.sending,
              wrapLabel: true,
              onPressed: state.sending ? null : onStart,
            ),
        ],
      ),
    );
  }
}

/// Navbatda yoki o'girilmoqda: jonli belgi (qum soat / "yozmoqda" — harakatdan
/// keyin dam oladi, uzoq kutishda ham to'xtovsiz kadr yo'q), holat va uzun
/// yozuv izohi.
class _WaitingView extends StatelessWidget {
  const _WaitingView({required this.queued, required this.subtitle});

  final bool queued;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _Panel(
      icon: queued ? AppIcons.duoHourglass : AppIcons.duoChatText,
      title: queued ? l.transcriptQueued : l.transcriptProcessing,
      note: l.transcriptLongNote,
      top: subtitle.isEmpty ? null : _Subtitle(subtitle),
    );
  }
}

/// 409 / 403 / 404: sababi; davom etayotgan yoki hali yozilmagan yozuvda — "Qayta tekshirish".
class _BlockView extends StatelessWidget {
  const _BlockView({required this.block, required this.onRecheck});

  final CallTranscriptBlock block;
  final Future<void> Function() onRecheck;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recheck = block == CallTranscriptBlock.recordingInProgress || block == CallTranscriptBlock.notStored;
    return _Panel(
      icon: switch (block) {
        CallTranscriptBlock.recordingInProgress => AppIcons.duoHourglass,
        CallTranscriptBlock.forbidden || CallTranscriptBlock.notParticipant => AppIcons.duoLock,
        _ => AppIcons.duoWarning,
      },
      title: callTranscriptBlockTitle(l, block),
      text: callTranscriptBlockText(l, block),
      action: recheck
          ? AppButton(
              label: l.transcriptRecheck,
              kind: AppButtonKind.tonal,
              wrapLabel: true,
              onPressed: () => unawaited(onRecheck()),
            )
          : null,
    );
  }
}

/// Tayyor matn: "Avtomatik matn" izohi, til va davomiylik, keyin vaqtli
/// bo'laklar (dangasa ro'yxat — uzun qo'ng'iroq) yoki bitta matn. Hammasi
/// belgilab nusxa olinadi ([SelectionArea]).
class _ReadyView extends StatelessWidget {
  const _ReadyView({required this.transcript, required this.subtitle, required this.onCopy, required this.onShare});

  final Transcript transcript;
  final String subtitle;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = transcript;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final meta = [
      if (subtitle.isNotEmpty) subtitle,
      if (transcriptLangName(l, t.lang) case final name? when name.isNotEmpty) name,
      if ((t.durationSeconds ?? 0) > 0) transcriptClock(t.durationSeconds!),
    ].join(' · ');
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (meta.isNotEmpty)
            Text(
              meta,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.info, size: 16, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.transcriptMachineNote,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
          // Nusxa va `.txt` — faqat matn bo'lsa; joy bo'lmasa — ustma-ust.
          if (!t.noSpeech) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  label: l.transcriptCopy,
                  icon: AppIcons.copy,
                  kind: AppButtonKind.tonal,
                  expand: false,
                  wrapLabel: true,
                  onPressed: onCopy,
                ),
                AppButton(
                  label: l.transcriptShare,
                  icon: AppIcons.share,
                  kind: AppButtonKind.tonal,
                  expand: false,
                  wrapLabel: true,
                  onPressed: onShare,
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (t.noSpeech) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: 24 + bottom),
        children: [
          header,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: AppCard(child: Text(l.transcriptNoSpeech, style: theme.textTheme.bodyLarge)),
          ),
        ],
      );
    }
    final body = theme.textTheme.bodyLarge?.copyWith(height: 1.45);
    final time = theme.textTheme.labelMedium?.copyWith(
      color: cs.primary,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final segments = t.segments;
    return SelectionArea(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: 24 + bottom),
        itemCount: 1 + (segments.isEmpty ? 1 : segments.length),
        itemBuilder: (context, i) {
          if (i == 0) return header;
          if (segments.isEmpty) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Text(maskContacts(t.text), style: body),
            );
          }
          final s = segments[i - 1];
          final clock = transcriptClock(s.start);
          return Semantics(
            label: l.transcriptSegmentA11y(clock, s.text),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(clock, style: time),
                  const SizedBox(height: 2),
                  Text(maskContacts(s.text), style: body),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Sarlavha ostidagi izoh (qo'ng'iroq turi va vaqti).
class _Subtitle extends StatelessWidget {
  const _Subtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 429: "Qayta urinish · 0:42" — sanoq tugaguncha nofaol, keyin oddiy tugma.
/// Soat soniyada bir marta, faqat sanoq davomida.
class _CountdownButton extends ConsumerStatefulWidget {
  const _CountdownButton({required this.until, required this.onTap});

  final DateTime until;
  final VoidCallback onTap;

  @override
  ConsumerState<_CountdownButton> createState() => _CountdownButtonState();
}

class _CountdownButtonState extends ConsumerState<_CountdownButton> {
  Timer? _tick;

  int get _left {
    final ms = widget.until.difference(ref.read(transcriptClockProvider)()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_CountdownButton old) {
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
    final time = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
    return AppButton(
      label: left <= 0 ? l.commonRetry : l.voiceTextRetryIn(time),
      wrapLabel: true,
      onPressed: left <= 0 ? widget.onTap : null,
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
    children: [
      const Skeleton(width: 160, height: 12),
      const SizedBox(height: 18),
      for (var i = 0; i < 6; i++) ...[
        const Skeleton(width: 44, height: 11),
        const SizedBox(height: 8),
        const Skeleton(height: 14),
        const SizedBox(height: 6),
        const FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 0.7,
          child: Skeleton(height: 14),
        ),
        const SizedBox(height: 18),
      ],
    ],
  );
}
