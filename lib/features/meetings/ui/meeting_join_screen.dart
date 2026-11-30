import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_actions.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';

/// Taklif bo'yicha uchrashuvga qo'shilish (`meeting_invite` bildirishnomasi
/// va havolasi; hamma rol; xona a'zosi bo'lmasa ham — web
/// `IncomingCallWatcher.tsx` 291-337: "the invitee isn't a chat-room member",
/// `CallRoom` tokenni o'zi oladi).
///
/// Ochilishi bilan: `GET /calls/invited` dan shu uchrashuv (turi, nomi, men
/// tashkilotchimi — topilmasa video, qatnashchi) → join-token → qo'ng'iroq
/// ekrani; sahifa o'zi yopiladi (stekda oldingi sahifa bo'lmasa — bosh
/// sahifaga). Uchrashuv allaqachon tugagan — «Uchrashuv tugagan»; 403/404 —
/// «topilmadi yoki sizga ochiq emas»; boshqa xato — [ErrorView] va «Qayta
/// urinish». Shu qo'ng'iroq hozir ochiq bo'lsa — uning ekrani.
class MeetingJoinScreen extends ConsumerStatefulWidget {
  const MeetingJoinScreen({super.key, required this.roomId, required this.callId});

  final String roomId;
  final String callId;

  @override
  ConsumerState<MeetingJoinScreen> createState() => _MeetingJoinScreenState();
}

/// Holat: ulanmoqda, tugagan, topilmadi, LiveKit ma'lumoti yo'q yoki xato.
enum _JoinView { joining, ended, missing, noCreds, failed }

class _MeetingJoinScreenState extends ConsumerState<MeetingJoinScreen> {
  _JoinView _view = _JoinView.joining;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_join);
  }

  Future<void> _join() async {
    if (!mounted) return;
    setState(() {
      _view = _JoinView.joining;
      _error = null;
    });
    final roomId = widget.roomId.trim();
    final callId = widget.callId.trim();
    if (roomId.isEmpty || callId.isEmpty) {
      setState(() => _view = _JoinView.missing);
      return;
    }
    if (MeetingActions.inCall(ref.read(activeCallProvider), callId)) {
      final calls = ref.read(activeCallProvider.notifier);
      _close();
      calls.showScreen();
      return;
    }
    // Turi, nomi va tashkilotchisi — taklifdan (bo'lmasa video, qatnashchi).
    MeetingItem? row;
    try {
      final items = await ref.read(meetingsRepositoryProvider).list();
      for (final m in items) {
        if (m.callId == callId) {
          row = m;
          break;
        }
      }
    } catch (_) {
      // Ro'yxat o'qilmasa ham join-token bilan urinib ko'riladi.
    }
    if (!mounted) return;
    if (row != null && !MeetingRules.live.contains(row.callStatus)) {
      setState(() => _view = _JoinView.ended);
      return;
    }
    final me = ref.read(sessionProvider).user?.id ?? '';
    CallSession session;
    try {
      session = await ref
          .read(meetingActionsProvider)
          .joinIds(
            roomId: roomId,
            callId: callId,
            callType: row?.callType ?? 'video',
            title: row?.title ?? '',
            isCaller: row != null && MeetingRules.mine(row, me),
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _view = e is ApiError && (e.isForbidden || e.isNotFound) ? _JoinView.missing : _JoinView.failed;
      });
      return;
    }
    if (!mounted) return;
    if (!session.canJoin) {
      setState(() => _view = _JoinView.noCreds);
      return;
    }
    // Avval sahifa yopiladi, keyin qo'ng'iroq (ildiz navigatorida) ochiladi.
    final calls = ref.read(activeCallProvider.notifier);
    _close();
    unawaited(calls.open(session));
  }

  /// Sahifa yopiladi: stekda oldingi sahifa bo'lsa — unga, aks holda rolning
  /// bosh sahifasiga.
  void _close() {
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      unawaited(Navigator.of(context).maybePop());
      return;
    }
    if (router.canPop()) {
      router.pop();
      return;
    }
    final seller = ref.read(sessionProvider).user?.isSeller ?? false;
    router.go(seller ? Routes.cabinet : Routes.clientHome);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final back = WideButton(label: l.commonBack, kind: WideButtonKind.secondary, onPressed: _close);
    final retry = OutlinedButton.icon(
      onPressed: () => unawaited(_join()),
      icon: const Icon(AppIcons.refresh, size: 18),
      label: Text(l.commonRetry),
    );
    final Widget body = switch (_view) {
      _JoinView.joining => _Joining(text: l.meetingsJoining),
      _JoinView.ended => EmptyView(
        icon: AppIcons.duoVideo,
        title: l.meetingsJoinEndedTitle,
        message: l.meetingsJoinEndedText,
        action: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: back),
      ),
      _JoinView.missing => EmptyView(
        icon: AppIcons.duoLock,
        message: l.meetingsJoinNotFound,
        action: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: back),
      ),
      _JoinView.noCreds => EmptyView(icon: AppIcons.duoWarning, message: l.meetingsJoinFailed, action: retry),
      _JoinView.failed => ErrorView(error: _error, onRetry: () => unawaited(_join())),
    };
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.meetingsTitle, maxLines: 1)),
      ),
      body: body,
    );
  }
}

/// Ulanmoqda: jonli video belgisi va matn (harakat — [IconBadge] qoidasi
/// bo'yicha, "Harakatni kamaytirish"da harakatsiz).
class _Joining extends StatelessWidget {
  const _Joining({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconBadge(icon: AppIcons.duoVideo, size: EmptyView.badgeSize),
              const SizedBox(height: EmptyView.badgeGap),
              Text(text, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              const SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 2.4)),
            ],
          ),
        ),
      ),
    );
  }
}
