import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show GestureBinding;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_platform.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_recorder.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_note_recorder_bar.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_permission_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

import 'chat_voice_hold.dart';

/// Yozish qatori: fayl biriktirish, yumaloq matn maydoni va dumaloq tugma —
/// matn yoki fayl bo'lsa "Yuborish", bo'sh bo'lsa (va [onVoiceNote] berilsa)
/// "Ovozli xabar yozish" (mikrofon). Mikrofon bosilganda qator o'rnida yozish
/// paneli ([VoiceNoteRecorderBar]) chiqadi: to'lqin, vaqt, pauza/davom,
/// 10 daqiqa chegarasi, eshitib ko'rish, "Yuborish" va "O'chirish".
///
/// Qo'ng'iroq paytida yozilmaydi (qisqa xabar); mikrofon ruxsati rad etilgan
/// bo'lsa — "Sozlamalarni ochish" oynasi.
///
/// Telegram'dagidek (2026-11-26): mikrofonni BOSIB TURISH — darhol yoziladi, katta ko'k doira
/// va qulf chiqadi ([ChatVoiceHoldOverlay]); chapga surilsa — bekor, tepaga — qulflanadi (panel,
/// qo'lni qo'yib gapirish mumkin), qo'yib yuborilsa — yuboriladi. Qisqa bosish — avvalgidek panel.
class ChatComposer extends ConsumerStatefulWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.hint,
    required this.hasFiles,
    required this.onAttach,
    required this.onSend,
    this.onVoiceNote,
  });

  final TextEditingController controller;
  final String hint;

  /// Fayl tanlangan bo'lsa, bo'sh matn bilan ham yuborsa bo'ladi.
  final bool hasFiles;
  final VoidCallback onAttach;
  final VoidCallback onSend;

  /// Tayyor ovozli xabar (fayl endi chaqiruvchiniki). null — mikrofon yo'q.
  final ValueChanged<VoiceNoteFile>? onVoiceNote;

  @override
  ConsumerState<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends ConsumerState<ChatComposer> {
  TextEditingController get controller => widget.controller;
  String get hint => widget.hint;
  bool get hasFiles => widget.hasFiles;
  VoidCallback get onAttach => widget.onAttach;
  VoidCallback get onSend => widget.onSend;
  ValueChanged<VoiceNoteFile>? get onVoiceNote => widget.onVoiceNote;

  final _micKey = GlobalKey();
  int? _pointer;
  bool _routed = false;
  final _hold = ValueNotifier<VoiceHold?>(null);
  OverlayEntry? _overlay;
  Timer? _holdTimer;
  Offset? _downAt;

  /// Barmoq hali bosib turibdi (hold boshlanishi kutilmoqda yoki davom etmoqda).
  bool _pressing = false;

  /// Bosib turib boshlangan yozuv (qisqa bosish emas).
  bool _holding = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    if (_routed) GestureBinding.instance.pointerRouter.removeGlobalRoute(_route);
    _removeOverlay();
    _hold.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  // ── Bosib turib yozish ─────────────────────────────────────────────

  void _onDown(PointerDownEvent e) {
    _pointer = e.pointer;
    _downAt = e.position;
    _pressing = true;
    _holdTimer?.cancel();
    // Qisqa bosishdan ajratish uchun biroz kutiladi.
    _holdTimer = Timer(const Duration(milliseconds: 220), _beginHold);
  }

  Future<void> _beginHold() async {
    if (!_pressing || !mounted) return;
    _holding = true;
    FocusScope.of(context).unfocus();
    final box = _micKey.currentContext?.findRenderObject() as RenderBox?;
    final result = await ref.read(voiceRecorderProvider.notifier).start();
    if (!mounted) return;
    if (result != VoiceStartResult.started) {
      _holding = false;
      _showStartProblem(result);
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    if (!_pressing) {
      // Ruxsat oynasi turganda barmoq ko'tarildi — yozuv qulflangan paneldek davom etadi.
      _holding = false;
      return;
    }
    _hold.value = const VoiceHold();
    // Barmoq umumiy kuzatiladi: yozish qatori almashganda mikrofon tugmasi daraxtdan chiqadi.
    final id = _pointer;
    if (id != null) {
      GestureBinding.instance.pointerRouter.addGlobalRoute(_route);
      _routed = true;
    }
    if (box != null && box.attached) {
      final rect = box.localToGlobal(Offset.zero) & box.size;
      _overlay = OverlayEntry(
        builder: (_) => ChatVoiceHoldOverlay(anchor: rect, hold: _hold),
      );
      Overlay.of(context, rootOverlay: true).insert(_overlay!);
    }
    setState(() {});
  }

  void _route(PointerEvent e) {
    if (e.pointer != _pointer) return;
    if (e is PointerMoveEvent) {
      _onMove(e);
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      unawaited(_release(e));
    }
  }

  void _onMove(PointerMoveEvent e) {
    final h = _hold.value;
    final start = _downAt;
    if (!_holding || h == null || start == null) return;
    final d = e.position - start;
    final next = VoiceHold(dx: math.min(0, d.dx), dy: math.min(0, d.dy));
    _hold.value = next;
    if (next.cancelProgress >= 1) {
      // Chapga surildi — bekor.
      unawaited(HapticFeedback.heavyImpact());
      _endHold();
      unawaited(ref.read(voiceRecorderProvider.notifier).discard());
    } else if (next.lockProgress >= 1) {
      // Tepaga surildi — qulf: yozish davom etadi, qator o'rnida panel (pauza, eshitish, yuborish).
      unawaited(HapticFeedback.mediumImpact());
      _endHold();
    }
  }

  void _onUp(PointerEvent e) {
    _pressing = false;
    final timer = _holdTimer;
    _holdTimer = null;
    if (timer != null && timer.isActive) {
      // Qisqa bosish — avvalgidek panel bilan yozish.
      timer.cancel();
      unawaited(_startVoice());
    }
    // Bosib turishning qo'yib yuborilishi — umumiy kuzatuvda ([_route]).
  }

  Future<void> _release(PointerEvent e) async {
    _pressing = false;
    if (!_holding) return;
    final cancelled = e is PointerCancelEvent;
    _endHold();
    final rec = ref.read(voiceRecorderProvider.notifier);
    if (cancelled) {
      await rec.discard();
      return;
    }
    // Qo'yib yuborildi — yuboriladi (juda qisqa bo'lsa — tashlanadi va yo'riqnoma).
    final note = await rec.finish();
    if (!mounted) return;
    if (note == null) {
      showSnack(context, AppLocalizations.of(context).chatVoiceHoldHint);
      return;
    }
    onVoiceNote?.call(note);
  }

  void _endHold() {
    if (_routed) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_route);
      _routed = false;
    }
    _holding = false;
    _hold.value = null;
    _removeOverlay();
    if (mounted) setState(() {});
  }

  void _showStartProblem(VoiceStartResult result) {
    final l = AppLocalizations.of(context);
    switch (result) {
      case VoiceStartResult.denied:
        unawaited(showMicDeniedSheet(context, openSettings: ref.read(voiceNotePlatformProvider).openSettings));
      case VoiceStartResult.inCall:
        showSnack(context, l.voiceNoteInCall);
      case VoiceStartResult.failed:
        showSnack(context, l.voiceNoteFailed);
      case VoiceStartResult.started:
        break;
    }
  }

  Future<void> _startVoice() async {
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final result = await ref.read(voiceRecorderProvider.notifier).start();
    if (!mounted) return;
    switch (result) {
      case VoiceStartResult.started:
        unawaited(HapticFeedback.mediumImpact());
      case VoiceStartResult.denied:
        await showMicDeniedSheet(context, openSettings: ref.read(voiceNotePlatformProvider).openSettings);
      case VoiceStartResult.inCall:
        showSnack(context, l.voiceNoteInCall);
      case VoiceStartResult.failed:
        showSnack(context, l.voiceNoteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final voice = onVoiceNote;
    final recording = voice != null && ref.watch(voiceRecorderProvider.select((s) => s.active));
    final motion = motionDurationOf(context, const Duration(milliseconds: 220));
    // Bosib turilganda — Telegram'dagi qator (barmoq umumiy kuzatiladi — [_route]).
    final child = _holding && _hold.value != null
        ? KeyedSubtree(
            key: const ValueKey('voice-hold'),
            child: ChatVoiceHoldStrip(hold: _hold),
          )
        : recording
        ? VoiceNoteRecorderBar(key: const ValueKey('voice-bar'), onSend: voice)
        : KeyedSubtree(key: const ValueKey('text-row'), child: _textRow(context));
    // "Harakatni kamaytirish"da AnimatedSize ishlatilmaydi (nol muddatda o'zini qayta "iflos" qiladi).
    if (motion == Duration.zero) return child;
    return AnimatedSize(
      duration: motion,
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(duration: motion, child: child),
    );
  }

  Widget _textRow(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final pill = OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none);
    final motion = motionDurationOf(context, const Duration(milliseconds: 220));
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            tooltip: l.chatAttach,
            onPressed: onAttach,
            style: IconButton.styleFrom(foregroundColor: cs.onSurfaceVariant),
            icon: const Icon(AppIcons.attach, size: 23),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15.5),
              decoration: InputDecoration(
                hintText: hint,
                // Katta matnda yo'riqnoma "…" bilan kesilmaydi — ikkinchi qatorga o'tadi.
                hintMaxLines: 2,
                isDense: true,
                filled: true,
                fillColor: dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
                border: pill,
                enabledBorder: pill,
                focusedBorder: pill,
                disabledBorder: pill,
                // Bosish maydoni kamida 48 pt (bir qatorda: 12,5 + 23 + 12,5).
                contentPadding: const EdgeInsets.fromLTRB(16, 12.5, 16, 12.5),
              ),
            ),
          ),
          const SizedBox(width: 6),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final on = value.text.trim().isNotEmpty || hasFiles;
              final mic = !on && onVoiceNote != null;
              // Almashganda yangi tugma "otilib" chiqadi; eskisi darhol yo'qoladi — bir
              // joyda ikki tugma ustma-ust turmaydi (bosish doim ko'rinib turganiga tushadi).
              return TweenAnimationBuilder<double>(
                key: ValueKey(mic),
                tween: Tween(begin: motion == Duration.zero ? 1.0 : 0.6, end: 1),
                duration: motion,
                curve: Curves.easeOutBack,
                builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                child: mic
                    ? _micButton(context)
                    : AnimatedScale(
                        key: const ValueKey('chat-send'),
                        scale: on ? 1 : 0.88,
                        duration: motion,
                        curve: on ? Curves.easeOutBack : Curves.easeOut,
                        child: IconButton.filled(
                          tooltip: l.chatSend,
                          onPressed: on ? onSend : null,
                          style: IconButton.styleFrom(
                            // Tema hamma IconButton belgisini `onSurface` qiladi — to'ldirilganida oq.
                            backgroundColor: cs.primary,
                            foregroundColor: cs.onPrimary,
                            disabledBackgroundColor: dark ? cs.surfaceContainerHighest : cs.surfaceContainerHigh,
                            disabledForegroundColor: cs.onSurfaceVariant.withValues(alpha: 0.7),
                            fixedSize: const Size(44, 44),
                            minimumSize: const Size(44, 44),
                          ),
                          icon: const Icon(AppIcons.sendFill, size: 20),
                        ),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Mikrofon: qisqa bosish — yozish paneli; bosib turish — Telegram'dagidek yozish.
  /// Bosish [Listener] da eshitiladi (tugma o'zi bosishni olmaydi), barmoq siljishi ham shu yerda.
  Widget _micButton(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Listener(
      key: _micKey,
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      onPointerCancel: _onUp,
      child: Semantics(
        button: true,
        label: l.voiceNoteRecord,
        onTap: () => unawaited(_startVoice()),
        child: ExcludeSemantics(
          child: IconButton.filled(
            key: const ValueKey('chat-mic'),
            tooltip: l.voiceNoteRecord,
            // Bosish [Listener] da — tugma faqat ko'rinish va ripple uchun.
            onPressed: () {},
            style: IconButton.styleFrom(
              backgroundColor: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1),
              foregroundColor: dark ? cs.onPrimaryContainer : cs.primary,
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
            ),
            icon: const Icon(AppIcons.micFill, size: 21),
          ),
        ),
      ),
    );
  }
}
