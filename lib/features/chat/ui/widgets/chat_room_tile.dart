import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import '../../data/models/secure_room.dart';
import '../../logic/chat_peer.dart';
import '../../logic/chat_text.dart';
import 'chat_avatar.dart';
import 'chat_labels.dart';

/// Suhbatlar ro'yxatidagi xona — Telegram'dagidek (2026-11-26, egasi: "Telegram'ga o'xshasin, to'liq ajralib
/// turishlari, maydonlari"): tekis qator (karta emas), chapda katta dumaloq avatar (yopilgan — qulf, Tezkor advokat —
/// chaqmoq belgisi), o'ngda: ism (qalin) va vaqt; ostida ko'k izoh (rol · xizmat · ish raqami); oxirgi xabar ikki
/// qatorgacha ("Siz:" — o'zingizniki, ✓✓ bilan) va o'ngda o'qilmaganlar soni (ko'k doira) yoki holat. Pastda avatar
/// chetidan boshlanadigan ingichka chiziq.
class ChatRoomTile extends StatelessWidget {
  const ChatRoomTile({
    super.key,
    required this.room,
    required this.peer,
    required this.fallbackTitle,
    required this.onTap,
    this.service = '',
    this.workId = '',
    this.divider = true,
    this.pinned = false,
    this.muted = false,
    this.selected,
  });

  final SecureRoom room;
  final ChatPeer peer;

  /// Ism noma'lum bo'lsa ("Chat #3").
  final String fallbackTitle;
  final VoidCallback onTap;

  /// Tezkor advokat xonasi: xizmat nomi va ish raqami ('' — oddiy xona).
  final String service;
  final String workId;

  /// Pastdagi ajratuvchi chiziq (oxirgi qatorda — yo'q).
  final bool divider;

  /// Qadalgan (o'qilmagan bo'lmasa — o'ng pastda 📌) va ovozsiz (ism yonida qo'ng'iroqcha, son kulrang).
  final bool pinned;
  final bool muted;

  /// Tanlash rejimida: true/false — avatar ustida belgi; null — rejim yo'q.
  final bool? selected;

  static const avatarRadius = 28.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final unread = room.unreadBadge;
    final last = room.lastMessage;
    final preview = chatPreview(l, last);
    final status = room.status.trim().toLowerCase();
    final closed = status.isNotEmpty && status != 'active' && status != 'open';
    final prefix = last == null || isLegacyReaction(last.messageType) || isHiddenNotice(last.messageType, last.content)
        ? ''
        : last.isMine
        ? '${l.chatYouPrefix} '
        : (peer.group && last.senderName.trim().isNotEmpty ? '${last.senderName.trim()}: ' : '');
    final title = peer.name.isNotEmpty
        ? peer.name
        : (service.isNotEmpty ? service : (room.title == null ? fallbackTitle : serverText(context, room.title)));
    final meta = [
      if (peer.role.isNotEmpty) chatRoleLabel(l, peer.role),
      if (service.isNotEmpty) service,
      if (workId.isNotEmpty) '#$workId',
      if (room.isCancellationDiscussion) l.chatCancellationDiscussion,
      if (closed) chatStatusLabel(l, room.status),
    ].join(' · ');
    final hot = unread > 0;
    final grey = cs.onSurfaceVariant;
    final time = chatListTime(l, room.stamp);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ChatAvatar(
                      name: peer.name,
                      group: peer.group,
                      radius: avatarRadius,
                      badge: closed ? AppIcons.lock : (service.isNotEmpty ? AppIcons.lightningFill : null),
                      badgeColor: closed ? grey : cs.primary,
                    ),
                    if (selected != null) Positioned(right: -2, bottom: -2, child: _SelectMark(selected: selected!)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: divider
                        ? Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6), width: 0.6))
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 9, 16, 9),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: avatarRadius * 2 * scale.toDouble()),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16.5,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                    if (muted) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        AppIcons.bellSlash,
                                        key: const ValueKey('chat-tile-muted'),
                                        size: 15,
                                        color: grey,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (last?.isMine == true) ...[
                                const SizedBox(width: 6),
                                Icon(AppIcons.checks, size: 16, color: cs.primary),
                              ],
                              if (time.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Text(
                                  time,
                                  style: theme.textTheme.labelMedium?.copyWith(color: hot ? cs.primary : grey),
                                ),
                              ],
                            ],
                          ),
                          if (meta.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: closed ? grey : cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (preview.icon != null) ...[
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(preview.icon, size: 15, color: grey),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  '$prefix${excerpt(preview.text)}',
                                  maxLines: meta.isNotEmpty ? 1 : 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(color: grey, height: 1.3),
                                ),
                              ),
                              if (hot) ...[
                                const SizedBox(width: 8),
                                _UnreadBadge(count: unread, label: l.chatUnreadCount(unread), muted: muted),
                              ] else if (pinned) ...[
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(
                                    AppIcons.pushPinFill,
                                    key: const ValueKey('chat-tile-pinned'),
                                    size: 16,
                                    color: grey,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O'qilmaganlar soni: ko'k doira / kapsula (Telegram'dagidek).
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count, required this.label, this.muted = false});

  final int count;
  final String label;

  /// Ovozsiz chat — kulrang (Telegram kabi).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: muted
            ? cs.onSurfaceVariant.withValues(alpha: 0.55)
            : (theme.brightness == Brightness.dark ? AppColors.brandBlue : cs.primary),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        semanticsLabel: label,
        style: theme.textTheme.labelSmall?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w700, height: 1),
      ),
    );
  }
}

/// Tanlash rejimidagi belgi: bo'sh doira yoki ko'k ✓ (silliq almashadi).
class _SelectMark extends StatelessWidget {
  const _SelectMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? cs.primary : cs.surface,
        border: Border.all(color: selected ? cs.surface : cs.outline, width: 2),
      ),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        scale: selected ? 1 : 0,
        child: Icon(AppIcons.check, size: 14, color: cs.onPrimary),
      ),
    );
  }
}
