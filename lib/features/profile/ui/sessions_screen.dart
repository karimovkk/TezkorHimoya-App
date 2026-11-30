import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/user_session.dart';
import 'package:tezkor_himoya_app/features/profile/logic/sessions_controller.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/action_error.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/footnote.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/scrollable_fill.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/session_tile.dart';

/// Faol sessiyalar (`GET /auth/sessions`) va ularni yopish
/// (`DELETE /auth/sessions/{id}`). Bitta karta ichida; shu qurilma birinchi.
/// Shu qurilmaning sessiyasi yopilsa — chiqiladi.
class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  final _busy = <String>{};

  Future<void> _revoke(UserSession s) async {
    final l = AppLocalizations.of(context);
    // Pastki oyna (ilova uslubi): qurilma belgisi, qizil "Chiqarish".
    final ok = await confirmDialog(
      context,
      icon: AppIcons.duoDevices,
      title: l.profileSessionRevokeTitle,
      message: s.current == true ? l.profileSessionRevokeCurrentText : l.profileSessionRevokeText,
      confirmLabel: l.profileSessionRevoke,
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy.add(s.id));
    try {
      await ref.read(sessionsProvider.notifier).revoke(s.id);
    } catch (e) {
      if (mounted) showActionError(context, l.profileSessionRevokeFailed, e);
    } finally {
      if (mounted) setState(() => _busy.remove(s.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.profileMenuSessions)),
      body: RefreshIndicator.adaptive(
        // Xato ekranda ko'rsatiladi.
        onRefresh: () => ref.refresh(sessionsProvider.future).then<void>((_) {}, onError: (_) {}),
        child: AsyncView<List<UserSession>>(
          value: ref.watch(sessionsProvider),
          onRetry: () => ref.invalidate(sessionsProvider),
          loading: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(height: 18),
                      const Row(
                        children: [
                          Skeleton(width: 42, height: 42, radius: 12),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [Skeleton(width: 180), SizedBox(height: 8), Skeleton(width: 130, height: 12)],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          isEmpty: (list) => list.isEmpty,
          empty: ScrollableFill(
            child: EmptyView(message: l.profileSessionsEmpty, icon: AppIcons.duoDevices),
          ),
          data: (list) {
            // Shu qurilma birinchi, qolganlari server tartibida.
            final sorted = [...list.where((s) => s.current == true), ...list.where((s) => s.current != true)];
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                FadeSlideIn(
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, s) in sorted.indexed) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              thickness: 1,
                              indent: 72,
                              color: cs.outlineVariant.withValues(alpha: 0.6),
                            ),
                          SessionTile(
                            session: s,
                            busy: _busy.contains(s.id),
                            onRevoke: _busy.isEmpty ? () => _revoke(s) : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                FadeSlideIn(delay: const Duration(milliseconds: 60), child: Footnote(l.profileSessionsHint)),
              ],
            );
          },
        ),
      ),
    );
  }
}
