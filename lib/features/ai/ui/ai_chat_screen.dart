import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chat_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chat_state.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_entry.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_guest_quota_controller.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_pending_drafts.dart';
import 'package:tezkor_himoya_app/features/ai/ui/ai_locations.dart';
import 'package:tezkor_himoya_app/features/ai/ui/route_query.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_answer_view.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_appear.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_avatar.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_composer.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_failure_tile.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_guest_gate.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_intro_view.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_notice_box.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_question_bubble.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_thinking_view.dart';

/// Bitta AI suhbati. [chatId] = [AiLimits.draftChatId] — yangi chat (birinchi
/// savolda yaratiladi). Javob `POST .../messages` javobida keladi; kutish
/// paytida "yozmoqda" nuqtalari, qadam va o'tgan vaqt ko'rsatiladi.
///
/// Tasma pastdan boshlanadi (eng yangisi pastda); javob kelganda uning
/// boshi ekran tepasiga keltiriladi — uzun javob boshidan o'qiladi.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key, required this.chatId, this.guest = false, this.initialQuestion});

  final String chatId;
  final bool guest;

  /// Ixtiyoriy: yangi chat ochilganda darhol yuboriladigan savol. Berilmasa,
  /// yo'ldagi `?q=` o'qiladi (bosh sahifadagi AI kartasi → `AiHomeScreen`
  /// → `aiChatLocation(..., question:)`).
  final String? initialQuestion;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  late final AiChatArgs _args = _argsFor(widget.chatId);
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _seeded = false;

  /// Ko'rsatilgan elementlar: ekran ochilganda bor bo'lganlari va paydo
  /// bo'lib bo'lganlari qayta animatsiya qilinmaydi.
  final _shown = Set<AiEntry>.identity();
  bool _primed = false;

  /// Har element uchun barqaror kalit (javob boshini ekranga keltirish uchun).
  final _keys = Expando<GlobalKey>();

  /// Pastga qaytish tugmasi ko'rinadimi. Alohida bildirgich: chegaradan
  /// o'tilganda faqat tugma qayta quriladi (avval butun suhbat surish
  /// o'rtasida qayta qurilardi — 2026-11-21, iPhone 11 Pro).
  final _away = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _away.dispose();
    super.dispose();
  }

  AiChatController get _notifier => ref.read(aiChatProvider(_args).notifier);

  /// Yangi chat — o'z holati. Mavjud chat "yangi chat" sifatida yaratilgan va
  /// javobi hali kutilayotgan bo'lsa — o'sha tirik holat (kutish ko'rinadi).
  AiChatArgs _argsFor(String chatId) {
    final guest = widget.guest;
    if (chatId == AiLimits.draftChatId) {
      return (chatId: chatId, guest: guest, draftKey: DateTime.now().microsecondsSinceEpoch);
    }
    final draftKey = ref.read(aiPendingDraftsProvider).draftKeyOf(chatId, guest: guest);
    return draftKey == null
        ? (chatId: chatId, guest: guest, draftKey: 0)
        : (chatId: AiLimits.draftChatId, guest: guest, draftKey: draftKey);
  }

  /// Yozish maydonidagi savol.
  void _send(String text) {
    if (text.trim().isEmpty) return;
    _input.clear();
    _notifier.send(text);
  }

  /// Tayyor yoki qo'shimcha savol (yozilgan matn o'chirilmaydi).
  void _ask(String text) => _notifier.send(text);

  GlobalKey _keyOf(AiEntry e) => _keys[e] ??= GlobalKey();

  void _onScroll() {
    _away.value = _scroll.hasClients && _scroll.offset > 320;
  }

  Duration get _motion => reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 300);

  /// Eng pastga (yangi savol va kutish ko'rinsin).
  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_motion == Duration.zero) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(0, duration: _motion, curve: Curves.easeOutCubic);
      }
    });
  }

  /// Element boshi ekran tepasiga (suhbat qisqa bo'lsa — joyida qoladi):
  /// kelgan javob boshidan o'qiladi. [jump] — animatsiyasiz.
  void _reveal(AiEntry e, {bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[e]?.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(ctx, alignment: 1, duration: jump ? Duration.zero : _motion, curve: Curves.easeOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = aiChatProvider(_args);
    final async = ref.watch(provider);
    final locked = widget.guest && ref.watch(aiGuestQuotaProvider) >= AiLimits.guestQuestions;

    ref.listen(provider, (prev, next) {
      final a = prev?.value;
      final b = next.value;
      if (a == null || b == null) return;
      if (b.sending && !a.sending) {
        _toBottom();
      } else if (b.entries.length > a.entries.length) {
        final last = b.entries.last;
        if (last.kind == AiEntryKind.answer) {
          _reveal(last);
        } else {
          _toBottom();
        }
      }
    });

    final seed = widget.chatId == AiLimits.draftChatId
        ? (widget.initialQuestion ?? routeQuery(context, 'q')).trim()
        : '';
    final current = async.value;
    if (!_primed && current != null) {
      _primed = true;
      _shown.addAll(current.entries);
      // Tarixdan ochilgan suhbat: oxirgi savol tepada, javobi ostida.
      final lastQuestion = current.entries.where((e) => e.kind == AiEntryKind.question).lastOrNull;
      if (lastQuestion != null) _reveal(lastQuestion, jump: true);
    }
    if (!_seeded && seed.isNotEmpty && current != null && current.isDraft && current.entries.isEmpty) {
      _seeded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ask(seed);
      });
    }

    final title = current != null && current.title.isNotEmpty
        ? serverText(context, current.title)
        : (widget.chatId == AiLimits.draftChatId && (current?.isDraft ?? true) ? l.aiNewChat : l.aiTitle);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _Header(title: title, typing: current?.sending ?? false),
        actions: [
          if (current != null && (!current.isDraft || current.entries.isNotEmpty))
            IconButton(
              tooltip: l.aiNewChat,
              icon: const Icon(AppIcons.newChat),
              onPressed: () => context.pushReplacement(aiChatLocation(AiLimits.draftChatId, guest: widget.guest)),
            ),
        ],
      ),
      body: AsyncView<AiChatState>(
        value: async,
        onRetry: () => ref.invalidate(provider),
        loading: const _ThreadSkeleton(),
        data: (s) => Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _thread(context, s, locked)),
                  PositionedDirectional(
                    end: 16,
                    bottom: 10,
                    child: ValueListenableBuilder<bool>(
                      valueListenable: _away,
                      builder: (context, away, _) => _DownButton(
                        visible: away && s.entries.isNotEmpty,
                        tooltip: l.aiScrollDown,
                        onPressed: _toBottom,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                child: AnimatedSwitcher(
                  duration: _motion,
                  child: locked
                      ? const AiGuestGate(key: ValueKey('gate'))
                      : AiComposer(
                          key: const ValueKey('composer'),
                          controller: _input,
                          sending: s.sending,
                          onSend: _send,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thread(BuildContext context, AiChatState s, bool locked) {
    if (s.entries.isEmpty && !s.sending) {
      final name = widget.guest ? '' : (ref.watch(sessionProvider.select((x) => x.user?.name)) ?? '');
      return AiIntroView(onAsk: locked ? null : _ask, userName: name.split(' ').first);
    }
    const padding = EdgeInsets.fromLTRB(16, 0, 16, 12);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        controller: _scroll,
        reverse: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: padding,
        child: ConstrainedBox(
          // Qisqa suhbat tepadan boshlanadi; uzuni pastdan (eng yangisi).
          constraints: BoxConstraints(minHeight: box.maxHeight - padding.vertical),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < s.entries.length; i++)
                KeyedSubtree(
                  key: _keyOf(s.entries[i]),
                  child: Padding(
                    padding: EdgeInsets.only(top: _gapBefore(s.entries, i)),
                    child: AiAppear(
                      animate: _shown.add(s.entries[i]),
                      alignment: s.entries[i].kind == AiEntryKind.question
                          ? Alignment.bottomRight
                          : Alignment.bottomLeft,
                      child: _entry(context, s, i, locked),
                    ),
                  ),
                ),
              if (s.sending)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: AiAppear(
                    alignment: Alignment.bottomLeft,
                    child: AiThinkingView(since: s.sendingSince ?? DateTime.now()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Yangi savol — yangi "navbat": oldidan kattaroq bo'shliq.
  static double _gapBefore(List<AiEntry> entries, int i) {
    if (i == 0) return 14;
    return entries[i].kind == AiEntryKind.question ? 24 : 14;
  }

  Widget _entry(BuildContext context, AiChatState s, int i, bool locked) {
    final l = AppLocalizations.of(context);
    final e = s.entries[i];
    switch (e.kind) {
      case AiEntryKind.question:
        return AiQuestionBubble(text: e.text);
      case AiEntryKind.answer:
        return AiAnswerView(
          content: e.text,
          sources: e.sources,
          contracts: e.contracts,
          interactive: i == s.entries.length - 1 && !s.sending && !locked,
          onAsk: _ask,
          onRetry: () => _notifier.askAgain(i),
          loadContract: (c) => _notifier.contractFile(c),
          showDocumentAction: !widget.guest,
        );
      case AiEntryKind.guestLimit:
        return AiNoticeBox(
          tone: AppTone.warning,
          icon: AppIcons.lock,
          child: Text(switch (e.guestReason) {
            AiGuestLimitReason.daily => l.aiGuestDailyLimit,
            AiGuestLimitReason.total => l.aiGuestTotalLimit,
            _ => l.aiLimitReached,
          }),
        );
      case AiEntryKind.unavailable:
        return AiNoticeBox(tone: AppTone.neutral, icon: AppIcons.info, child: Text(l.commonFeatureUnavailable));
      case AiEntryKind.failure:
        return AiFailureTile(error: e.error, onRetry: s.sending || locked ? null : () => _notifier.retryFailure(i));
    }
  }
}

/// Sarlavha: AI avatari, chat nomi va holat ("Tezkor Himoya AI" yoki
/// javob kutilayotganda "Javob yozilmoqda…").
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.typing});

  final String title;
  final bool typing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sub = theme.textTheme.bodySmall;
    return Row(
      children: [
        const AiAvatar(size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              AnimatedSwitcher(
                duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 220),
                layoutBuilder: (current, previous) =>
                    Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                child: Text(
                  typing ? l.aiTyping : l.aiHeroTitle,
                  key: ValueKey(typing),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sub?.copyWith(color: typing ? cs.primary : cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pastga qaytish tugmasi: tasma yuqoriga surilganda chiqadi.
class _DownButton extends StatelessWidget {
  const _DownButton({required this.visible, required this.tooltip, required this.onPressed});

  final bool visible;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final motion = reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 200);
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedScale(
        scale: visible ? 1 : 0.6,
        duration: motion,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: motion,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dark ? cs.surfaceContainerHigh : cs.surface,
              border: dark ? Border.all(color: cs.outlineVariant) : null,
              boxShadow: dark
                  ? null
                  : [BoxShadow(color: cs.shadow.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: IconButton(
              tooltip: tooltip,
              onPressed: onPressed,
              icon: Icon(AppIcons.arrowDown, size: 20, color: cs.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mavjud suhbat yuklanayotganda: savol va javob shaklidagi skelet.
class _ThreadSkeleton extends StatelessWidget {
  const _ThreadSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: AlignmentDirectional.centerEnd, child: Skeleton(width: 220, height: 44, radius: 18)),
          SizedBox(height: 20),
          Row(
            children: [
              Skeleton(width: 26, height: 26, radius: 13),
              SizedBox(width: 8),
              Skeleton(width: 110, height: 12),
            ],
          ),
          SizedBox(height: 10),
          Skeleton(height: 150, radius: 20),
          SizedBox(height: 24),
          Align(alignment: AlignmentDirectional.centerEnd, child: Skeleton(width: 170, height: 44, radius: 18)),
        ],
      ),
    );
  }
}
