import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_attachment.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_message.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_meta_provider.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_thread.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_thread_controller.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_call_ring_card.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_closed_bar.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_closed_card.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_composer.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_day_separator.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_labels.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_message_bubble.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_no_messages.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_read_only_bar.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_reopen_sheet.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_system_line.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_thread_skeleton.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_thread_title.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_ticket_header.dart';

/// Bitta murojaat: tepada kim bilan yozishilmoqda, ostida murojaat kartasi
/// (holat, mavzu, kategoriya, sana) va yozishma (meniki — o'ngda). Pastda
/// yozish qatori; yakunlangan suhbatda — xulosa, "Qayta ochish" va "Yangi
/// suhbat". Tortib yangilash; yangi xabar kelganda pastga suriladi.
///
/// Operator qo'ng'iroq boshlasa (`support.call_created`, 2026-11-23) — tepada
/// «Kiruvchi qo'ng'iroq · Qo'shilish» kartasi ([SupportCallRingCard]).
class SupportTicketScreen extends ConsumerStatefulWidget {
  const SupportTicketScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  ConsumerState<SupportTicketScreen> createState() => _SupportTicketScreenState();
}

class _SupportTicketScreenState extends ConsumerState<SupportTicketScreen> {
  final _scroll = ScrollController();
  final _text = TextEditingController();
  bool _sending = false;
  Object? _sendError;

  /// Foydalanuvchi pastda turibdi (yangi xabar kelsa pastga suriladi).
  bool _atBottom = true;

  /// Xabarlar ikki ketma-ket 5 daqiqa ichida — bitta navbat.
  static const _groupGap = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients) _atBottom = _scroll.position.extentAfter < 80;
    });
    _text.addListener(() {
      if (_sendError != null) setState(() => _sendError = null);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    super.dispose();
  }

  SupportThreadController get _ctrl => ref.read(supportThreadProvider(widget.ticketId).notifier);

  // ── Aylantirish ────────────────────────────────────────────────────

  void _onThread(SupportThread? prev, SupportThread next) {
    if (prev == null) {
      // Birinchi yuklanish: oxirgi xabarga (ro'yxat bir necha kadrda chiziladi).
      _jumpToBottom(3);
      return;
    }
    if (next.messages.length == prev.messages.length) return;
    final last = next.messages.isEmpty ? null : next.messages.last;
    final prevLast = prev.messages.isEmpty ? null : prev.messages.last;
    if (last != null && prevLast != null && last.id == prevLast.id) {
      // Eskiroq xabarlar tepaga qo'shildi: ko'rinib turgan joy saqlanadi.
      _keepPosition();
      return;
    }
    if (_atBottom || (last != null && next.isMine(last))) _animateToBottom();
  }

  void _jumpToBottom(int frames) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (_scroll.offset < max) _scroll.jumpTo(max);
      if (frames > 1) _jumpToBottom(frames - 1);
    });
  }

  void _animateToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(max);
      } else {
        unawaited(_scroll.animateTo(max, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic));
      }
    });
  }

  void _keepPosition() {
    if (!_scroll.hasClients) return;
    final before = _scroll.position.maxScrollExtent;
    final offset = _scroll.offset;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final delta = _scroll.position.maxScrollExtent - before;
      if (delta > 0) _scroll.jumpTo(offset + delta);
    });
  }

  // ── Amallar ────────────────────────────────────────────────────────

  Future<void> _refresh() async {
    try {
      await _ctrl.refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await _ctrl.send(text);
      if (mounted) _text.clear();
    } catch (e) {
      if (mounted) setState(() => _sendError = e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _loadOlder() async {
    try {
      await _ctrl.loadOlder();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _reopen() async {
    final l = AppLocalizations.of(context);
    final ok = await showSupportReopenSheet(context, onReopen: _ctrl.reopen);
    if (ok && mounted) showSnack(context, l.supportReopened);
  }

  Future<void> _openFile(SupportAttachment a) async {
    final l = AppLocalizations.of(context);
    if (!SupportThreadController.canOpen(a)) {
      showSnack(context, l.supportFileUnavailable);
      return;
    }
    try {
      final file = await _ctrl.download(a);
      final opened = await FileOpener.open(file, fallbackName: a.name.isNotEmpty ? a.name : 'file');
      if (!opened && mounted) showSnack(context, l.commonOpenFailed);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  // ── Ko'rinish ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = supportThreadProvider(widget.ticketId);
    ref.listen<AsyncValue<SupportThread>>(provider, (prev, next) {
      final value = next.value;
      if (value != null) _onThread(prev?.value, value);
    });
    final value = ref.watch(provider);
    final data = value.value;
    return Scaffold(
      appBar: AppBar(
        // Orqaga tugmasi bo'lmasa (masalan, havola orqali ochilganda) chetdan joy.
        titleSpacing: (ModalRoute.of(context)?.canPop ?? false) ? 0 : NavigationToolbar.kMiddleSpacing,
        title: data == null ? Text(l.supportUntitled) : SupportThreadTitle(thread: data),
      ),
      body: Column(
        children: [
          SupportCallRingCard(ticketId: widget.ticketId, callerName: data?.operatorName ?? ''),
          Expanded(
            child: value.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => const SupportThreadSkeleton(),
              error: (e, _) => e is ApiError && (e.isNotFound || e.isForbidden)
                  ? EmptyView(icon: AppIcons.duoSupport, title: l.supportMissingTitle, message: l.supportMissingText)
                  : ErrorView(error: e, onRetry: () => ref.invalidate(provider)),
              data: _thread,
            ),
          ),
          if (data != null) _bottom(data),
        ],
      ),
    );
  }

  Widget _bottom(SupportThread t) {
    if (t.canWrite) {
      return SupportComposer(
        controller: _text,
        sending: _sending,
        onSend: _send,
        error: _sendError == null ? null : errorText(context, _sendError),
        onCloseError: () => setState(() => _sendError = null),
      );
    }
    if (t.ticket.isClosed) {
      return SupportClosedBar(
        onReopen: t.canReopen ? _reopen : null,
        onNew: () => unawaited(context.push(Routes.supportNew)),
      );
    }
    return const SupportReadOnlyBar();
  }

  Widget _thread(SupportThread t) {
    final l = AppLocalizations.of(context);
    final meta = ref.watch(supportMetaProvider).value;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          FadeSlideIn(
            child: SupportTicketHeader(thread: t, meta: meta),
          ),
          if (t.hasOlder)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: t.loadingOlder
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
                      )
                    : TextButton.icon(
                        onPressed: _loadOlder,
                        icon: const Icon(AppIcons.collapse, size: 18),
                        label: Text(l.supportLoadOlder),
                      ),
              ),
            ),
          if (t.messages.isEmpty && !t.ticket.isClosed) const SupportNoMessages(),
          ..._rows(l, t),
          if (t.ticket.isClosed) ...[const SizedBox(height: 16), SupportClosedCard(ticket: t.ticket)],
        ],
      ),
    );
  }

  /// Kun ajratgichlari, tizim xabarlari va pufakchalar.
  List<Widget> _rows(AppLocalizations l, SupportThread t) {
    final lang = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    String dayLabel(DateTime day) {
      if (day == today) return l.supportToday;
      if (day == today.subtract(const Duration(days: 1))) return l.supportYesterday;
      return formatLongDate(day, dateLocale(lang, l.localeName));
    }

    final out = <Widget>[];
    DateTime? lastDay;
    SupportMessage? prev;
    for (final m in t.messages) {
      final at = m.createdAt?.toLocal();
      final day = at == null ? null : DateTime(at.year, at.month, at.day);
      if (day != null && day != lastDay) {
        out.add(SupportDaySeparator(key: ValueKey('day-${day.millisecondsSinceEpoch}'), label: dayLabel(day)));
        lastDay = day;
        prev = null;
      }
      final key = ValueKey('msg-${m.id.isNotEmpty ? m.id : out.length}');
      if (m.isSystem) {
        out.add(SupportSystemLine(key: key, message: m, fallback: l.supportRoleSystem));
        prev = null;
        continue;
      }
      final mine = t.isMine(m);
      final joins =
          prev != null &&
          prev.senderUserId == m.senderUserId &&
          prev.createdAt != null &&
          m.createdAt != null &&
          m.createdAt!.difference(prev.createdAt!).abs() <= _groupGap;
      out.add(
        SupportMessageBubble(
          key: key,
          message: m,
          mine: mine,
          joinsPrev: joins,
          senderLabel: mine || joins ? null : _senderLabel(l, t, m),
          onOpenFile: _openFile,
        ),
      );
      prev = m;
    }
    return out;
  }

  /// Boshqaning xabari ustidagi "Ism · Rol" (ism yo'q bo'lsa — rol yoki jamoa nomi).
  String _senderLabel(AppLocalizations l, SupportThread t, SupportMessage m) {
    final owner = t.ticket.clientUserId.isNotEmpty ? t.ticket.clientUserId : t.meId;
    final role = m.senderRole.isNotEmpty
        ? m.senderRole
        : (m.senderUserId.isNotEmpty && m.senderUserId != owner ? 'operator' : '');
    final roleText = supportRoleLabel(l, role);
    final name = m.senderName;
    if (name.isEmpty) return roleText.isNotEmpty ? roleText : l.supportTeamName;
    if (roleText.isEmpty || roleText.toLowerCase() == name.toLowerCase()) return name;
    return '$name · $roleText';
  }
}
