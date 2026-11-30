import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import '../../logic/chat_entry.dart';
import '../../logic/chat_room_controller.dart';

/// Iqtibosdan asl xabarga o'tish (web `jumpTo`): tasmadagi pufakchalar langar
/// bo'lib ro'yxatga yoziladi ([ChatJumpAnchor]) — har ro'yxat (Scrollable)
/// uchun o'z ro'yxati. Tasma dangasa quriladi: asl xabar hali chizilmagan
/// bo'lsa, ro'yxat u tomonga sahifama-sahifa suriladi, topilgach markazga
/// keltiriladi va [flashFor] yoritiladi.
class ChatJumpRegistry {
  ChatJumpRegistry._();

  static final _byScrollable = Expando<ChatJumpRegistry>('chatJump');

  static ChatJumpRegistry of(ScrollableState scrollable) => _byScrollable[scrollable] ??= ChatJumpRegistry._();

  /// Yoritish davomiyligi.
  static const flashFor = Duration(milliseconds: 1200);

  final _anchors = <String, _ChatJumpAnchorState>{};

  /// Yoritilayotgan xabar id ('' — yo'q).
  final flash = ValueNotifier<String>('');
  Timer? _flashTimer;

  void _add(String id, _ChatJumpAnchorState s) => _anchors[id] = s;

  void _remove(String id, _ChatJumpAnchorState s) {
    if (identical(_anchors[id], s)) _anchors.remove(id);
  }

  /// Chizilgan xabarning konteksti (null — hozir ekranda qurilmagan).
  BuildContext? contextOf(String id) {
    final s = _anchors[id];
    return s != null && s.mounted ? s.context : null;
  }

  /// Asl xabar qaysi tomonda: +1 — eskiroq (teskari tasmada yuqoriga), -1 — yangiroq.
  int directionTo(DateTime? at) {
    if (at == null) return 1;
    DateTime? oldest;
    DateTime? newest;
    for (final a in _anchors.values) {
      if (!a.mounted) continue;
      final t = a.widget.at;
      if (oldest == null || t.isBefore(oldest)) oldest = t;
      if (newest == null || t.isAfter(newest)) newest = t;
    }
    if (newest != null && at.isAfter(newest)) return -1;
    return 1;
  }

  /// Xabarni [flashFor] yoritadi (qayta bosilsa — boshidan).
  void highlight(String id) {
    _flashTimer?.cancel();
    flash.value = '';
    flash.value = id;
    _flashTimer = Timer(flashFor, () => flash.value = '');
  }
}

/// Tasmadagi xabar langari: ro'yxatga yoziladi va yoritilganda butun qator
/// orqasida och ko'k tasma paydo bo'lib, [ChatJumpRegistry.flashFor] ichida so'nadi
/// ("Harakatni kamaytirish"da — so'nishsiz). Tinch turganda qo'shimcha qatlam yo'q.
class ChatJumpAnchor extends StatefulWidget {
  const ChatJumpAnchor({super.key, required this.messageId, required this.at, required this.child});

  final String messageId;
  final DateTime at;
  final Widget child;

  @override
  State<ChatJumpAnchor> createState() => _ChatJumpAnchorState();
}

class _ChatJumpAnchorState extends State<ChatJumpAnchor> with SingleTickerProviderStateMixin {
  ChatJumpRegistry? _registry;
  AnimationController? _glow;
  bool _still = false;
  Timer? _stillTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrollable = Scrollable.maybeOf(context);
    final next = scrollable == null ? null : ChatJumpRegistry.of(scrollable);
    if (identical(next, _registry)) return;
    _detach();
    _registry = next;
    next?._add(widget.messageId, this);
    next?.flash.addListener(_onFlash);
  }

  @override
  void didUpdateWidget(ChatJumpAnchor old) {
    super.didUpdateWidget(old);
    if (old.messageId != widget.messageId) {
      _registry?._remove(old.messageId, this);
      _registry?._add(widget.messageId, this);
    }
  }

  void _detach() {
    _registry?._remove(widget.messageId, this);
    _registry?.flash.removeListener(_onFlash);
    _registry = null;
  }

  @override
  void dispose() {
    _detach();
    _stillTimer?.cancel();
    _glow?.dispose();
    super.dispose();
  }

  void _onFlash() {
    if (!mounted || _registry?.flash.value != widget.messageId) return;
    if (reduceMotionOf(context)) {
      _stillTimer?.cancel();
      setState(() => _still = true);
      _stillTimer = Timer(ChatJumpRegistry.flashFor, () {
        if (mounted) setState(() => _still = false);
      });
      return;
    }
    final glow = _glow ??= AnimationController(vsync: this, duration: ChatJumpRegistry.flashFor)
      ..addListener(() {
        if (mounted) setState(() {});
      });
    glow.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final glow = _glow;
    final running = glow != null && glow.isAnimating;
    if (!running && !_still) return widget.child;
    // Avval to'liq, keyingi qismida so'nadi.
    final t = _still ? 1.0 : 1 - Curves.easeIn.transform(((glow!.value - 0.35) / 0.65).clamp(0, 1));
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.16 * t)),
      child: widget.child,
    );
  }
}

/// Tasmadan tashqaridan (masalan, yozish maydoni ustidagi javob qatoridan)
/// asl xabarga o'tish: ro'yxat [scroll] boshqaruvchisi orqali topiladi.
Future<void> jumpToChatMessageIn(
  ScrollController scroll,
  BuildContext context, {
  required String roomId,
  required String messageId,
}) async {
  if (!scroll.hasClients) return;
  final at = scroll.position.context.notificationContext;
  final scrollable = at == null ? null : Scrollable.maybeOf(at);
  if (scrollable == null) return;
  await jumpToChatMessage(context, roomId: roomId, messageId: messageId, scrollable: scrollable);
}

/// Iqtibos bosildi: asl xabarga o'tadi. Asl xabar tasmada yo'q bo'lsa — tarix
/// bir marta qayta o'qiladi; baribir topilmasa (o'chirilgan) — qisqa xabar.
/// [scrollable] — tasma (berilmasa — [context] ning o'zi tasma ichida).
Future<void> jumpToChatMessage(
  BuildContext context, {
  required String roomId,
  required String messageId,
  ScrollableState? scrollable,
}) async {
  scrollable ??= Scrollable.maybeOf(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final missing = AppLocalizations.of(context).chatToolsQuoteMissing;
  final animate = !reduceMotionOf(context);
  void tellMissing() {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(missing)));
  }

  final list = scrollable;
  if (list == null || messageId.isEmpty) return;
  DateTime? timeOf() {
    for (final e in container.read(chatRoomProvider(roomId)).value?.entries ?? const <ChatEntry>[]) {
      if (e is MessageEntry && e.message.id == messageId) return e.at;
    }
    return null;
  }

  var at = timeOf();
  if (at == null) {
    final found = await container.read(chatRoomProvider(roomId).notifier).ensureMessage(messageId);
    if (!found) {
      tellMissing();
      return;
    }
    await WidgetsBinding.instance.endOfFrame;
    at = timeOf();
  }
  if (!list.mounted) return;
  final ok = await chatJumpTo(list, messageId: messageId, at: at, animate: animate);
  if (!ok) tellMissing();
}

/// [scrollable] ro'yxatini [messageId] xabariga suradi va yoritadi. false — topilmadi.
Future<bool> chatJumpTo(
  ScrollableState scrollable, {
  required String messageId,
  DateTime? at,
  bool animate = true,
}) async {
  final registry = ChatJumpRegistry.of(scrollable);
  var target = registry.contextOf(messageId);
  // Hali chizilmagan: o'sha tomonga sahifama-sahifa (ko'pi bilan 150 marta).
  for (var i = 0; target == null && i < 150 && scrollable.mounted; i++) {
    final position = scrollable.position;
    final step = position.viewportDimension * 0.8 * registry.directionTo(at);
    final next = (position.pixels + step).clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    if ((next - position.pixels).abs() < 1) break;
    position.jumpTo(next);
    await WidgetsBinding.instance.endOfFrame;
    target = registry.contextOf(messageId);
  }
  if (target == null || !target.mounted) return false;
  await Scrollable.ensureVisible(
    target,
    alignment: 0.5,
    duration: animate ? const Duration(milliseconds: 320) : Duration.zero,
    curve: Curves.easeOutCubic,
  );
  registry.highlight(messageId);
  return true;
}
