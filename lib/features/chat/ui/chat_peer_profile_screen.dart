import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart' show DownloadedFile;
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/profile_action_row.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import '../data/models/secure_participant.dart';
import '../logic/chat_entry.dart';
import '../logic/chat_image_provider.dart';
import '../logic/chat_local.dart';
import '../logic/chat_presence.dart';
import '../logic/chat_room_controller.dart';
import '../logic/chat_sent_images.dart';
import '../logic/chat_shared.dart';
import '../logic/chat_text.dart';
import 'widgets/chat_avatar.dart';
import 'widgets/chat_image_viewer.dart';
import 'widgets/chat_labels.dart';
import 'widgets/chat_voice_message.dart';

/// Profildan chatga qaytadigan amal: qo'ng'iroq, qidirish yoki xabarga o'tish (chat xonasi bajaradi — ruxsat,
/// faol qo'ng'iroq va xatolar bitta joyda).
enum ChatProfileAction { audio, video, search, jump }

class ChatProfileResult {
  const ChatProfileResult(this.action, {this.messageId = ''});

  final ChatProfileAction action;
  final String messageId;
}

/// Profil uchun xona ma'lumoti (chat xonasi hisoblab beradi).
class ChatPeerProfileArgs {
  const ChatPeerProfileArgs({
    required this.roomId,
    required this.name,
    this.peerId = '',
    this.role = '',
    this.group = false,
    this.people = 0,
    this.members = const [],
    this.audio = false,
    this.video = false,
    this.finished = false,
    this.orderLabel = '',
    this.orderIsRequest = false,
    this.orderRoute = '',
    this.peerRoute = '',
    this.peerRouteLabel = '',
  });

  final String roomId;
  final String name;

  /// Ikki kishilik xonadagi suhbatdosh (onlayn holati uchun).
  final String peerId;
  final String role;
  final bool group;
  final int people;
  final List<SecureParticipant> members;

  /// Qo'ng'iroq tugmalari (xona ruxsat bergan turlar).
  final bool audio;
  final bool video;
  final bool finished;

  /// Buyurtma yoki Tezkor so'rov: xizmat va ish raqami ('' — qator yo'q), bosilsa — [orderRoute].
  final String orderLabel;
  final bool orderIsRequest;
  final String orderRoute;

  /// Mijozga — advokat profili, advokatga — mijoz kartasi ('' — qator yo'q).
  final String peerRoute;
  final String peerRouteLabel;
}

/// Suhbatdosh haqida — Telegram'dagidek (2026-11-28, egasi: "sarlavha bosilsa hudi telegramdaqa chiqsin"):
/// katta avatar (chat sarlavhasidan uchib keladi), ism va holat ("onlayn" / "bugun 01:44 da bo'lgan"),
/// to'rtta tugma — Qo'ng'iroq · Ovozsiz · Qidirish · Yana, ma'lumot kartasi (kim, buyurtma, xavfsizlik,
/// profil yoki mijoz kartasi) va xonadagi Media · Fayllar · Ovozli. Surilganda avatar kichrayib so'nadi,
/// tepada ism paydo bo'ladi; pastga tortilsa avatar kattalashadi. Telefon raqami ko'rsatilmaydi (kontaktlar
/// chatda yashirin). Qo'ng'iroq va qidiruv — chat xonasining o'zida ([ChatProfileResult]).
class ChatPeerProfileScreen extends ConsumerStatefulWidget {
  const ChatPeerProfileScreen({super.key, required this.args});

  final ChatPeerProfileArgs args;

  static const callKey = ValueKey('chat-profile-call');
  static const muteKey = ValueKey('chat-profile-mute');
  static const searchKey = ValueKey('chat-profile-search');
  static const moreKey = ValueKey('chat-profile-more');

  /// Chat sarlavhasidagi va profildagi avatar (uchib o'tadi).
  static String heroTag(String roomId) => 'chat-peer-avatar-$roomId';

  static Future<ChatProfileResult?> open(BuildContext context, ChatPeerProfileArgs args) =>
      Navigator.of(context, rootNavigator: true).push<ChatProfileResult>(
        MaterialPageRoute(
          settings: const RouteSettings(name: 'chat-peer-profile'),
          builder: (_) => ChatPeerProfileScreen(args: args),
        ),
      );

  @override
  ConsumerState<ChatPeerProfileScreen> createState() => _ChatPeerProfileScreenState();
}

class _ChatPeerProfileScreenState extends ConsumerState<ChatPeerProfileScreen> {
  final _scroll = ScrollController();
  final _offset = ValueNotifier<double>(0);
  ChatSharedKind? _tab;

  ChatPeerProfileArgs get _a => widget.args;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _offset.value = _scroll.offset);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    super.dispose();
  }

  void _done(ChatProfileResult r) => Navigator.of(context).pop(r);

  Future<void> _toggleMute(bool muted) async {
    final l = AppLocalizations.of(context);
    final local = ref.read(chatLocalProvider.notifier);
    if (muted) {
      local.unmute(_a.roomId);
      showSnack(context, l.chatUnmuted);
      return;
    }
    final period = await showSelectSheet<ChatMuteFor>(
      context,
      title: l.chatMuteTitle,
      options: [
        SelectOption(value: ChatMuteFor.hour, label: l.chatMuteHour, icon: AppIcons.timer),
        SelectOption(value: ChatMuteFor.eightHours, label: l.chatMute8h, icon: AppIcons.timer),
        SelectOption(value: ChatMuteFor.day, label: l.chatMuteDay, icon: AppIcons.timer),
        SelectOption(value: ChatMuteFor.forever, label: l.chatMuteForever, icon: AppIcons.bellSlash),
      ],
    );
    if (period == null || !mounted) return;
    local.mute(_a.roomId, period);
    showSnack(context, l.chatMuted);
  }

  Future<void> _more({required bool videoInMenu}) async {
    final l = AppLocalizations.of(context);
    final s = ref.read(chatLocalProvider);
    final pinned = s.isPinned(_a.roomId);
    final archived = s.isArchived(_a.roomId);
    final choice = await showSelectSheet<String>(
      context,
      title: _a.name,
      options: [
        if (videoInMenu) SelectOption(value: 'video', label: l.chatVideoCall, icon: AppIcons.video),
        SelectOption(
          value: 'pin',
          label: pinned ? l.chatMenuUnpin : l.chatMenuPin,
          icon: pinned ? AppIcons.pushPinSlash : AppIcons.pushPin,
        ),
        SelectOption(
          value: 'archive',
          label: archived ? l.chatMenuUnarchive : l.chatMenuArchive,
          icon: AppIcons.archive,
        ),
      ],
    );
    if (choice == null || !mounted) return;
    final local = ref.read(chatLocalProvider.notifier);
    switch (choice) {
      case 'video':
        _done(const ChatProfileResult(ChatProfileAction.video));
      case 'pin':
        if (local.togglePin(_a.roomId) == ChatPinResult.full) showSnack(context, l.chatPinFull);
      case 'archive':
        local.setArchived(_a.roomId, !archived);
        showSnack(context, archived ? l.chatUnarchived : l.chatArchived);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final a = _a;
    final presence = a.group || a.peerId.isEmpty
        ? null
        : ref.watch(chatPresenceProvider(a.roomId).select((m) => m[a.peerId]));
    final seen = chatPresenceText(l, presence, now: DateTime.now());
    final online = presence?.onlineAt(DateTime.now()) ?? false;
    // Ism ostida — onlayn holati; noma'lum bo'lsa — roli (u holda kartada "Kim" qatori takrorlanmaydi).
    final roleInStatus = !a.group && seen.isEmpty && a.role.isNotEmpty;
    final status = a.group
        ? (a.people > 0 ? l.chatParticipants(a.people) : '')
        : (roleInStatus ? chatRoleLabel(l, a.role) : seen);
    final muted = ref.watch(chatLocalProvider.select((s) => s.isMuted(a.roomId, DateTime.now())));
    final entries = ref.watch(chatRoomProvider(a.roomId).select((v) => v.value?.entries)) ?? const <ChatEntry>[];
    final hidden = ref.watch(chatLocalProvider.select((s) => s.hidden[a.roomId])) ?? const <String>{};
    final shared = ChatShared.from(entries, hidden: hidden);
    final kinds = shared.kinds;
    final tab = kinds.contains(_tab) ? _tab! : (kinds.isEmpty ? null : kinds.first);
    final callVideo = !a.audio && a.video;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    final tiles = <ProfileAction>[
      if (a.audio || a.video)
        ProfileAction(
          key: ChatPeerProfileScreen.callKey,
          icon: callVideo ? AppIcons.video : AppIcons.call,
          label: callVideo ? l.chatProfileVideo : l.chatProfileCall,
          onTap: () => _done(ChatProfileResult(callVideo ? ChatProfileAction.video : ChatProfileAction.audio)),
        ),
      ProfileAction(
        key: ChatPeerProfileScreen.muteKey,
        icon: muted ? AppIcons.bellSlash : AppIcons.notifications,
        label: muted ? l.chatSwipeUnmute : l.chatSwipeMute,
        onTap: () => unawaited(_toggleMute(muted)),
      ),
      ProfileAction(
        key: ChatPeerProfileScreen.searchKey,
        icon: AppIcons.search,
        label: l.commonSearch,
        onTap: () => _done(const ChatProfileResult(ChatProfileAction.search)),
      ),
      ProfileAction(
        key: ChatPeerProfileScreen.moreKey,
        icon: AppIcons.more,
        label: l.chatProfileMore,
        onTap: () => unawaited(_more(videoInMenu: a.audio && a.video)),
      ),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ValueListenableBuilder<double>(
          valueListenable: _offset,
          builder: (context, off, _) {
            // Katta ism sarlavha ostiga kirgach — tepada kichik ism va fon.
            final t = ((off - 120) / 40).clamp(0.0, 1.0);
            return AppBar(
              backgroundColor: theme.scaffoldBackgroundColor.withValues(alpha: t),
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              notificationPredicate: (_) => false,
              centerTitle: true,
              title: Opacity(
                opacity: t,
                child: Text(a.name, maxLines: 1, softWrap: false, overflow: TextOverflow.fade),
              ),
            );
          },
        ),
      ),
      body: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: top + 8)),
          SliverToBoxAdapter(
            child: _Head(
              roomId: a.roomId,
              name: a.name,
              status: status,
              online: online && !a.group,
              group: a.group,
              offset: _offset,
            ),
          ),
          SliverToBoxAdapter(
            child: FadeSlideIn(
              delay: const Duration(milliseconds: 60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: ProfileActionRow(actions: tiles),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: a.group ? _Members(members: a.members) : _InfoCard(args: a, showRole: !roleInStatus),
              ),
            ),
          ),
          if (kinds.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
                child: Column(
                  children: [
                    Icon(AppIcons.gallery, size: 40, color: cs.onSurfaceVariant.withValues(alpha: 0.6)),
                    const SizedBox(height: 10),
                    Text(
                      l.chatSharedEmpty,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                child: CapsuleFilterBar<ChatSharedKind>(
                  items: [
                    for (final k in kinds)
                      CapsuleFilter(
                        value: k,
                        label: switch (k) {
                          ChatSharedKind.media => l.chatSharedMedia,
                          ChatSharedKind.files => l.chatSharedFiles,
                          ChatSharedKind.voice => l.chatSharedVoice,
                        },
                        count: shared.of(k).length,
                      ),
                  ],
                  value: tab!,
                  onChanged: (k) => setState(() => _tab = k),
                ),
              ),
            ),
            SliverFilterSwitcher(
              filterKey: tab,
              sliver: switch (tab) {
                ChatSharedKind.media => _MediaGrid(roomId: a.roomId, items: shared.media, onJump: _jump),
                ChatSharedKind.files => _FileList(roomId: a.roomId, items: shared.files, onJump: _jump),
                ChatSharedKind.voice => _VoiceList(roomId: a.roomId, items: shared.voice, onJump: _jump),
              },
            ),
          ],
          SliverToBoxAdapter(child: SizedBox(height: 32 + bottom)),
        ],
      ),
    );
  }

  void _jump(String messageId) => _done(ChatProfileResult(ChatProfileAction.jump, messageId: messageId));
}

/// Katta avatar, ism va holat. Surilganda avatar kichrayib so'nadi; pastga tortilsa kattalashadi (Telegram).
class _Head extends StatelessWidget {
  const _Head({
    required this.roomId,
    required this.name,
    required this.status,
    required this.online,
    required this.group,
    required this.offset,
  });

  final String roomId;
  final String name;
  final String status;
  final bool online;
  final bool group;
  final ValueListenable<double> offset;

  static const _radius = 48.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final still = reduceMotionOf(context);
    final avatar = Hero(
      tag: ChatPeerProfileScreen.heroTag(roomId),
      flightShuttleBuilder: (_, _, _, _, to) => FittedBox(child: to.widget),
      child: ChatAvatar(name: name, group: group, radius: _radius),
    );
    return ValueListenableBuilder<double>(
      valueListenable: offset,
      builder: (context, off, child) {
        final pull = still ? 0.0 : (-off / 260).clamp(0.0, 0.3);
        final t = still ? 0.0 : (off / 120).clamp(0.0, 1.0);
        return Column(
          children: [
            Transform.scale(
              scale: (1 + pull) * (1 - 0.35 * t),
              alignment: Alignment.bottomCenter,
              child: Opacity(opacity: (1 - t * 0.9).clamp(0.0, 1.0), child: child),
            ),
            const SizedBox(height: 12),
            Opacity(
              opacity: (1 - t * 1.2).clamp(0.0, 1.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (status.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        status,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: online ? cs.primary : cs.onSurfaceVariant,
                          fontWeight: online ? FontWeight.w600 : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
      child: avatar,
    );
  }
}

Color _cardColor(ThemeData theme) => ProfileActionRow.cardColor(theme);

/// Ma'lumot kartasi (Telegram'dagi "mobile / username / bio" o'rnida): kim, buyurtma, xavfsizlik va havola.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.args, this.showRole = true});

  final ChatPeerProfileArgs args;
  final bool showRole;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final a = args;
    final rows = <Widget>[
      if (showRole && a.role.isNotEmpty) _InfoRow(label: l.chatProfileRole, value: chatRoleLabel(l, a.role)),
      if (a.orderLabel.isNotEmpty)
        _InfoRow(
          key: const ValueKey('chat-profile-order'),
          label: a.orderIsRequest ? l.chatProfileRequest : l.chatProfileOrder,
          value: a.orderLabel,
          onTap: a.orderRoute.isEmpty ? null : () => openRoute(context, a.orderRoute),
        ),
      _InfoRow(
        label: l.chatProfileSecurity,
        value: a.finished ? l.chatProfileFinished : l.chatSecured,
        note: a.finished ? '' : l.chatProfileSecuredNote,
        icon: AppIcons.shieldCheck,
      ),
      if (a.peerRoute.isNotEmpty)
        _LinkRow(
          key: const ValueKey('chat-profile-peer-link'),
          label: a.peerRouteLabel,
          onTap: () => openRoute(context, a.peerRoute),
        ),
    ];
    return Material(
      color: _cardColor(theme),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, r) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 0.5, indent: 16, color: cs.outlineVariant),
            r,
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({super.key, required this.label, required this.value, this.note = '', this.icon, this.onTap});

  final String label;
  final String value;
  final String note;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (icon != null) ...[Icon(icon, size: 16, color: cs.primary), const SizedBox(width: 6)],
                      Expanded(
                        child: Text(
                          value,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: onTap == null ? null : cs.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(note, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
            if (onTap != null) Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
    return onTap == null ? body : InkWell(onTap: onTap, child: body);
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(AppIcons.chevronRight, size: 18, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Guruh: ishtirokchilar ro'yxati.
class _Members extends StatelessWidget {
  const _Members({required this.members});

  final List<SecureParticipant> members;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: _cardColor(theme),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(l.chatProfileMembers, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ),
          for (final (i, p) in members.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 0.5, indent: 64, color: cs.outlineVariant),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    ChatAvatar(name: p.name, radius: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name.isEmpty ? chatRoleLabel(l, p.role) : p.name,
                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (p.role.isNotEmpty && p.name.isNotEmpty)
                            Text(
                              chatRoleLabel(l, p.role),
                              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rasm (telefondagi yoki serverdagi) va videolar — 3 ustunli to'r. Bosilsa — to'liq ekran, bosib turilsa — chatda.
class _MediaGrid extends StatelessWidget {
  const _MediaGrid({required this.roomId, required this.items, required this.onJump});

  final String roomId;
  final List<MessageEntry> items;
  final ValueChanged<String> onJump;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, i) => _MediaCell(
          key: ValueKey('chat-shared-${items[i].message.id}'),
          roomId: roomId,
          entry: items[i],
          onJump: onJump,
        ),
        childCount: items.length,
      ),
    ),
  );
}

class _MediaCell extends ConsumerWidget {
  const _MediaCell({super.key, required this.roomId, required this.entry, required this.onJump});

  final String roomId;
  final MessageEntry entry;
  final ValueChanged<String> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final m = entry.message;
    final image = m.file?.isImage ?? false;
    final name = m.file?.fileName ?? '';
    final cache = (MediaQuery.devicePixelRatioOf(context) * 140).round();
    Widget picture = ColoredBox(color: cs.surfaceContainerHighest);
    ImageProvider? full;
    Uint8List? bytes;
    if (image) {
      final local = entry.localFile?.path ?? ref.read(chatSentImagesProvider).pathOf(roomId, m.id);
      if (local != null && File(local).existsSync()) {
        full = FileImage(File(local));
      } else {
        bytes = ref.watch(chatImageBytesProvider((roomId: roomId, messageId: m.id))).value;
        if (bytes != null) full = MemoryImage(bytes);
      }
      if (full != null) {
        picture = Image(
          image: ResizeImage.resizeIfNeeded(cache, null, full),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => ColoredBox(
            color: cs.surfaceContainerHighest,
            child: Icon(AppIcons.brokenImage, color: cs.onSurfaceVariant),
          ),
        );
      }
    } else {
      // Video: kichik nusxa serverda yo'q — to'q katak va ▶.
      picture = ColoredBox(
        color: cs.inverseSurface,
        child: Center(child: Icon(AppIcons.playFill, color: cs.onInverseSurface, size: 28)),
      );
    }
    final title = isMachineFileName(name) || name.isEmpty ? l.chatImageGeneric : name;
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () async {
          if (!image) {
            await _openFile(context, ref, roomId, entry);
            return;
          }
          final provider = full;
          if (provider == null) return;
          await Navigator.of(context, rootNavigator: true).push<void>(
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => ChatImageViewer(
                image: provider,
                title: title,
                onDownload: bytes == null
                    ? null
                    : () => unawaited(FileOpener.open(DownloadedFile(bytes: bytes!, fileName: name))),
              ),
            ),
          );
        },
        onLongPress: () {
          unawaited(HapticFeedback.mediumImpact());
          onJump(m.id);
        },
        child: ClipRRect(borderRadius: BorderRadius.circular(4), child: picture),
      ),
    );
  }
}

Future<void> _openFile(BuildContext context, WidgetRef ref, String roomId, MessageEntry entry) async {
  final l = AppLocalizations.of(context);
  try {
    final file = await ref.read(chatRoomProvider(roomId).notifier).download(entry.message.id);
    final ok = await FileOpener.open(file, fallbackName: FileOpener.safeName(entry.message.file?.fileName ?? 'file'));
    if (!ok && context.mounted) showSnack(context, l.commonOpenFailed);
  } catch (e) {
    if (context.mounted) showErrorSnack(context, e);
  }
}

String _when(AppLocalizations l, DateTime at) {
  final local = at.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  return day == today ? formatTime(local) : formatDateTime(local);
}

/// Fayllar: belgi (kengaytma bilan), nom, hajm va sana. Bosilsa — ochiladi (tizim ilovasi yoki ilova ko'ruvchisi).
class _FileList extends StatelessWidget {
  const _FileList({required this.roomId, required this.items, required this.onJump});

  final String roomId;
  final List<MessageEntry> items;
  final ValueChanged<String> onJump;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _FileRow(
        key: ValueKey('chat-shared-${items[i].message.id}'),
        roomId: roomId,
        entry: items[i],
        onJump: onJump,
      ),
    ),
  );
}

class _FileRow extends ConsumerStatefulWidget {
  const _FileRow({super.key, required this.roomId, required this.entry, required this.onJump});

  final String roomId;
  final MessageEntry entry;
  final ValueChanged<String> onJump;

  @override
  ConsumerState<_FileRow> createState() => _FileRowState();
}

class _FileRowState extends ConsumerState<_FileRow> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final m = widget.entry.message;
    final name = m.file?.fileName ?? '';
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    final shown = isMachineFileName(name) || name.isEmpty
        ? (ext.isEmpty ? l.chatFileGeneric : '${l.chatFileGeneric} · $ext')
        : name;
    final meta = [formatFileSize(m.file?.size ?? 0), _when(l, widget.entry.at)].where((s) => s.isNotEmpty).join(' · ');
    return Material(
      color: _cardColor(theme),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                await _openFile(context, ref, widget.roomId, widget.entry);
                if (mounted) setState(() => _busy = false);
              },
        onLongPress: () => widget.onJump(m.id),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(AppIcons.documentFill, size: 20, color: cs.primary),
                            if (ext.isNotEmpty && ext.length <= 4)
                              Text(
                                ext,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: cs.primary,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  height: 1.1,
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shown, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                      if (meta.isNotEmpty)
                        Text(meta, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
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

/// Ovozli xabarlar: kim va qachon, ostida o'sha pleer (chatdagi bilan bitta — mini pleer ham ishlaydi).
class _VoiceList extends ConsumerWidget {
  const _VoiceList({required this.roomId, required this.items, required this.onJump});

  final String roomId;
  final List<MessageEntry> items;
  final ValueChanged<String> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final e = items[i];
          final mine = e.message.senderId == me;
          final who = mine ? l.chatYouPrefix.replaceAll(':', '').trim() : chatSenderName(l, e.message.sender?.name);
          return Material(
            key: ValueKey('chat-shared-${e.message.id}'),
            color: _cardColor(theme),
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onLongPress: () => onJump(e.message.id),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ChatAvatar(name: mine ? '' : who, radius: 12),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(who, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                        ),
                        Text(_when(l, e.at), style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ChatVoiceMessage(roomId: roomId, entry: e),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
