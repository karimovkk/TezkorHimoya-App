import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/voice_note/widgets/voice_mini_player.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import '../data/models/secure_room.dart';
import '../logic/chat_access.dart';
import '../logic/chat_kind.dart';
import '../logic/chat_local.dart';
import '../logic/chat_peer.dart';
import '../logic/chat_rooms_controller.dart';
import '../logic/chat_urgent_records_controller.dart';
import '../logic/chat_voice_clip.dart';
import 'widgets/chat_appear.dart';
import 'widgets/chat_labels.dart';
import 'widgets/chat_folder_tabs.dart';
import 'widgets/chat_context_menu.dart';
import 'widgets/chat_room_menu.dart';
import 'widgets/chat_room_tile.dart';
import 'widgets/chat_swipe_actions.dart';

/// Xabarlar (mijoz va advokat menyusidagi tab): barcha maxfiy chat xonalari,
/// eng yangi faollik tepada. Ro'yxat user socket orqali jonli yangilanadi.
/// Mijoz bu yerda xona YARATMAYDI — xonalar buyurtma va so'rovlardan keladi.
/// Qidiruv va filtr ([CapsuleFilterBar]): o'qilmagan yoki xona turi (Tezkor
/// advokat, buyurtma, ish, boshqa — tur kapsulalari ro'yxatda bittadan ko'p
/// tur bo'lsagina).
///
/// Telegram imkoniyatlari (2026-11-26, egasi): qadalgan chatlar tepada (ko'pi bilan 5), ovozsiz
/// (kulrang son, umumiy songa qo'shilmaydi), arxiv (ro'yxat tepasida "Arxiv" qatori → shu sahifa
/// [archive] rejimida), bosib turish — ko'tarilgan qator va menyu, chapga/o'ngga surish — tugmalar,
/// "Tanlash" — bir nechtasiga birdan amal. Holat shu telefonda ([chatLocalProvider]).
class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key, this.archive = false});

  /// Arxivdagi chatlar sahifasi.
  final bool archive;

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  /// Filtr kalitlari: "Hammasi", "O'qilmagan" va xona turi ([ChatKind.name]).
  static const _all = 'all';
  static const _unread = 'unread';

  final _search = TextEditingController();
  bool _unreadOnly = false;
  ChatKind? _kind;

  /// Birinchi yuklashdagi xonalar (ketma-ket paydo bo'ladi) va ko'rsatilganlar
  /// (qayta animatsiya qilinmaydi). Keyin kelgan yangi xona — yumshoq chiqadi.
  Set<String>? _initialRooms;
  final _appeared = <String>{};

  /// Bosib turish menyusi uchun qatorlar kaliti.
  final _rowKeys = <String, GlobalKey>{};

  /// Tanlash rejimi (bo'sh emas — rejim yoqilgan).
  final _selected = <String>{};
  bool get _selecting => _selected.isNotEmpty;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(chatRoomsProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final allowed = ref.watch(chatAllowedProvider);
    final client = ref.watch(sessionProvider.select((s) => s.isClient));
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selecting) setState(_selected.clear);
      },
      child: Scaffold(
        // Telegram'dagidek: ro'yxat oq (qorong'ida — sahifa rangi) fonda, qatorlar orasida ingichka chiziq.
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? null : Theme.of(context).colorScheme.surface,
        appBar: _selecting
            ? AppBar(
                centerTitle: false,
                automaticallyImplyLeading: false,
                title: Text(l.chatSelectedCount(_selected.length)),
                actions: [
                  TextButton(
                    key: const ValueKey('chat-select-done'),
                    onPressed: () => setState(_selected.clear),
                    child: Text(l.chatSelectDone),
                  ),
                  const SizedBox(width: 8),
                ],
              )
            : AppBar(
                centerTitle: false,
                title: Text(widget.archive ? l.chatArchiveTitle : l.chatTitle),
                actions: widget.archive ? null : const [NotificationBell(), HelpAction(), SizedBox(width: 4)],
              ),
        body: !allowed
            ? EmptyView(icon: AppIcons.duoLock, message: l.chatNotAvailable)
            : AsyncView<List<SecureRoom>>(
                value: ref.watch(chatRoomsProvider),
                onRetry: () => ref.invalidate(chatRoomsProvider),
                isEmpty: (rooms) => rooms.isEmpty,
                loading: const _ListSkeleton(),
                empty: _Refreshable(
                  onRefresh: _refresh,
                  child: EmptyView(
                    icon: AppIcons.duoChats,
                    title: l.chatListEmptyTitle,
                    message: l.chatListEmptyText,
                    action: client
                        ? FilledButton.icon(
                            style: AppButton.tonalStyle(context, minimumSize: const Size(0, 46)),
                            onPressed: () => context.go(Routes.lawyersFiltered(view: 'all')),
                            icon: const Icon(AppIcons.findLawyer, size: 20),
                            label: Text(l.chatFindSpecialist),
                          )
                        : null,
                  ),
                ),
                data: _list,
              ),
        // Fayl yo'lda (skan yoki boshqa ilovadan): chat tanlanadi — fayl o'sha chatda yuborishga tayyor turadi.
        bottomNavigationBar: _selecting
            ? _SelectionBar(selected: _selected, onAction: _bulk)
            : ShareOutboxBar(hint: l.shareChatsBar),
      ),
    );
  }

  // ── Amallar ────────────────────────────────────────────────────────────

  List<ChatMenuAction<_RowAction>> _actionsFor(AppLocalizations l, SecureRoom room, ChatLocalState local) {
    final muted = local.isMuted(room.id, DateTime.now());
    final pinned = local.isPinned(room.id);
    final archived = local.isArchived(room.id);
    return [
      if (room.unreadBadge > 0)
        ChatMenuAction(value: _RowAction.read, label: l.chatMenuRead, icon: AppIcons.envelopeOpen),
      if (!archived)
        ChatMenuAction(
          value: _RowAction.pin,
          label: pinned ? l.chatMenuUnpin : l.chatMenuPin,
          icon: pinned ? AppIcons.pushPinSlash : AppIcons.pushPin,
        ),
      ChatMenuAction(
        value: _RowAction.mute,
        label: muted ? l.chatMenuUnmute : l.chatMenuMute,
        icon: muted ? AppIcons.notifications : AppIcons.bellSlash,
      ),
      ChatMenuAction(
        value: _RowAction.archive,
        label: archived ? l.chatMenuUnarchive : l.chatMenuArchive,
        icon: AppIcons.archive,
      ),
      ChatMenuAction(value: _RowAction.select, label: l.chatMenuSelect, icon: AppIcons.success),
      ChatMenuAction(value: _RowAction.delete, label: l.chatMenuDelete, icon: AppIcons.delete, danger: true),
    ];
  }

  Future<void> _act(_RowAction action, SecureRoom room) async {
    final l = AppLocalizations.of(context);
    final local = ref.read(chatLocalProvider.notifier);
    final state = ref.read(chatLocalProvider);
    switch (action) {
      case _RowAction.read:
        unawaited(ref.read(chatRoomsProvider.notifier).markRead(room.id));
      case _RowAction.pin:
        if (local.togglePin(room.id) == ChatPinResult.full) showSnack(context, l.chatPinFull);
      case _RowAction.mute:
        if (state.isMuted(room.id, DateTime.now())) {
          local.unmute(room.id);
          showSnack(context, l.chatUnmuted);
        } else {
          final period = await _pickMute(l);
          if (period == null || !mounted) return;
          local.mute(room.id, period);
          showSnack(context, l.chatMuted);
        }
      case _RowAction.archive:
        final archive = !state.isArchived(room.id);
        local.setArchived(room.id, archive);
        _undoSnack(archive ? l.chatArchived : l.chatUnarchived, () => local.setArchived(room.id, !archive));
      case _RowAction.select:
        setState(() => _selected.add(room.id));
      case _RowAction.delete:
        final deleted = await confirmChatDeleteFromList(context, ref, room.id);
        if (deleted) local.forget(room.id);
    }
  }

  Future<ChatMuteFor?> _pickMute(AppLocalizations l) => showSelectSheet<ChatMuteFor>(
    context,
    title: l.chatMuteTitle,
    options: [
      SelectOption(value: ChatMuteFor.hour, label: l.chatMuteHour, icon: AppIcons.timer),
      SelectOption(value: ChatMuteFor.eightHours, label: l.chatMute8h, icon: AppIcons.timer),
      SelectOption(value: ChatMuteFor.day, label: l.chatMuteDay, icon: AppIcons.timer),
      SelectOption(value: ChatMuteFor.forever, label: l.chatMuteForever, icon: AppIcons.bellSlash),
    ],
  );

  void _undoSnack(String text, VoidCallback undo) {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: SnackBarAction(label: l.chatUndo, onPressed: undo),
        ),
      );
  }

  /// Tanlanganlarga birdan amal.
  Future<void> _bulk(_RowAction action) async {
    final l = AppLocalizations.of(context);
    final ids = {..._selected};
    final local = ref.read(chatLocalProvider.notifier);
    switch (action) {
      case _RowAction.read:
        for (final id in ids) {
          unawaited(ref.read(chatRoomsProvider.notifier).markRead(id));
        }
        showSnack(context, l.chatMarkedRead);
      case _RowAction.mute:
        final period = await _pickMute(l);
        if (period == null || !mounted) return;
        for (final id in ids) {
          local.mute(id, period);
        }
        showSnack(context, l.chatMuted);
      case _RowAction.archive:
        final archive = !widget.archive;
        for (final id in ids) {
          local.setArchived(id, archive);
        }
        _undoSnack(archive ? l.chatArchived : l.chatUnarchived, () {
          for (final id in ids) {
            local.setArchived(id, !archive);
          }
        });
      case _RowAction.pin:
        for (final id in ids) {
          if (!ref.read(chatLocalProvider).isPinned(id) && local.togglePin(id) == ChatPinResult.full) {
            showSnack(context, l.chatPinFull);
            break;
          }
        }
      case _RowAction.select || _RowAction.delete:
        break;
    }
    if (mounted) setState(_selected.clear);
  }

  Future<void> _openMenu(SecureRoom room, Widget preview) async {
    final key = _rowKeys[room.id];
    if (key == null || _selecting) return;
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final picked = await showChatContextMenu<_RowAction>(
      context,
      anchor: key,
      preview: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: preview,
      ),
      actions: _actionsFor(l, room, ref.read(chatLocalProvider)),
    );
    if (picked == null || !mounted) return;
    await _act(picked, room);
  }

  Widget _list(List<SecureRoom> rooms) {
    final l = AppLocalizations.of(context);
    final me = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final seller = ref.watch(sessionProvider.select((s) => s.isSeller));
    final records = ref.watch(chatUrgentRecordsProvider).value ?? const {};
    final local = ref.watch(chatLocalProvider);
    final now = DateTime.now();
    final archivedRooms = rooms.where((r) => local.isArchived(r.id)).toList();
    // Arxiv sahifasida — faqat arxivdagilar; asosiy ro'yxatda — arxivsiz, qadalganlar tepada (o'z tartibida).
    rooms = widget.archive
        ? archivedRooms
        : [
            for (final id in local.pinned) ...rooms.where((r) => r.id == id && !local.isArchived(r.id)),
            ...rooms.where((r) => !local.isPinned(r.id) && !local.isArchived(r.id)),
          ];
    _initialRooms ??= {for (final r in rooms) r.id};
    final needle = _search.text.trim().toLowerCase();
    final rows = rooms.indexed.map((e) {
      final (i, room) = e;
      final record = records[room.id];
      return (
        index: i,
        room: room,
        peer: ChatPeer.of(room, me),
        kind: chatKindOf(room, records),
        workId: record?.workId ?? '',
        service: record == null ? '' : chatServiceLabel(l, record),
      );
    }).toList();
    final matched = rows.where((x) {
      if (needle.isEmpty) return true;
      return [
        x.peer.name,
        ...x.peer.others.map((p) => p.name),
        x.workId,
        x.service,
        x.room.title ?? '',
        serverText(context, x.room.title),
        x.room.lastMessage?.content ?? '',
        x.room.orderId ?? '',
      ].any((v) => v.toLowerCase().contains(needle));
    }).toList();
    final unreadRooms = matched.where((x) => x.room.unreadBadge > 0).length;
    // Tur chiplari faqat ro'yxatda bittadan ko'p tur bo'lsa (tanlangani doim qoladi).
    final kinds = ChatKind.values.where((k) => k == _kind || rows.any((x) => x.kind == k)).toList();
    final shown = matched.where((x) {
      if (_unreadOnly) return x.room.unreadBadge > 0;
      final kind = _kind;
      return kind == null || x.kind == kind;
    }).toList();

    // Filtrlar — ilovaning kapsula filtri (Buyurtmalardagidek; Material chip emas):
    // tanlangani to'liq ko'k, son nom yonida; doim bitta qator — sig'masa ekran
    // chetigacha suriladi (chetlari so'nadi). Kirishda «Hammasi».
    final filters = <CapsuleFilter<String>>[
      CapsuleFilter(value: _all, label: l.chatFilterAll),
      CapsuleFilter(value: _unread, label: l.chatFilterUnread, count: unreadRooms > 0 ? unreadRooms : null),
      if (kinds.length > 1)
        for (final k in kinds)
          CapsuleFilter(value: k.name, label: chatKindLabel(l, k), count: matched.where((x) => x.kind == k).length),
    ];
    final current = _unreadOnly ? _unread : (_kind?.name ?? _all);
    final showArchiveRow = !widget.archive && archivedRooms.isNotEmpty && needle.isEmpty && current == _all;
    // Tanlanganlar ro'yxatdan chiqib ketsa (arxiv, o'chirish) — tanlovdan ham.
    _selected.removeWhere((id) => !rooms.any((r) => r.id == id));

    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          // Chatdan chiqqandan keyin ham eshitilayotgan ovozli xabar (Telegram'dagidek).
          SliverToBoxAdapter(
            child: VoiceMiniPlayer(
              onOpen: (id) {
                final room = chatRoomOfVoice(id);
                if (room.isNotEmpty) context.push(Routes.chatFor(seller: seller, roomId: room));
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: _SearchField(controller: _search, onChanged: () => setState(() {})),
            ),
          ),
          // Telegram'dagi papka tablari (2026-11-26): matn, son va ostidagi ko'k chiziq.
          if (!widget.archive)
            SliverToBoxAdapter(
              child: ChatFolderTabs<String>(
                key: const ValueKey('chat-folder-tabs'),
                items: filters,
                value: current,
                hotValue: _unread,
                onChanged: (v) => setState(() {
                  _unreadOnly = v == _unread;
                  _kind = ChatKind.values.where((k) => k.name == v).firstOrNull;
                }),
              ),
            ),
          if (showArchiveRow)
            SliverToBoxAdapter(
              child: _ArchiveRow(
                count: archivedRooms.length,
                unread: archivedRooms.fold(0, (n, r) => n + r.unreadBadge),
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const ChatsScreen(archive: true))),
              ),
            ),
          if (shown.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                icon: widget.archive ? AppIcons.duoChats : AppIcons.duoSearch,
                message: widget.archive && needle.isEmpty
                    ? l.chatArchiveEmpty
                    : (_unreadOnly && needle.isEmpty ? l.chatUnreadEmpty : l.chatListNoMatch),
              ),
            )
          else
            // Filtr almashganda ro'yxat silliq paydo bo'ladi.
            SliverFilterSwitcher(
              filterKey: current,
              sliver: SliverPadding(
                // iOS'da ro'yxat shisha menyu ostidan o'tadi: oxiri uning ustida tugaydi.
                padding: EdgeInsets.fromLTRB(0, 2, 0, 24 + MediaQuery.paddingOf(context).bottom),
                sliver: SliverList.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final x = shown[i];
                    final id = x.room.id;
                    final first = _appeared.add(id);
                    final initial = _initialRooms!.contains(id);
                    final pinned = !widget.archive && local.isPinned(id);
                    final muted = local.isMuted(id, now);
                    final archived = local.isArchived(id);
                    Widget tile({bool divider = true, VoidCallback? onTap}) => ChatRoomTile(
                      room: x.room,
                      peer: x.peer,
                      service: x.service,
                      workId: x.workId,
                      fallbackTitle: l.chatRoomFallback(x.index + 1),
                      divider: divider,
                      pinned: pinned,
                      muted: muted,
                      selected: _selecting ? _selected.contains(id) : null,
                      onTap: onTap ?? () {},
                    );
                    final rowKey = _rowKeys.putIfAbsent(id, GlobalKey.new);
                    final cs = Theme.of(context).colorScheme;
                    return ChatAppear(
                      key: ValueKey(id),
                      animate: first && (!initial || i < 6),
                      delay: first && initial && i < 6 ? Duration(milliseconds: 40 * i) : Duration.zero,
                      child: ChatSwipeActions(
                        enabled: !_selecting,
                        start: [
                          if (x.room.unreadBadge > 0)
                            ChatSwipeAction(
                              id: 'read',
                              label: l.chatSwipeRead,
                              icon: AppIcons.envelopeOpenFill,
                              color: cs.primary,
                              onTap: () => _act(_RowAction.read, x.room),
                            ),
                          if (!archived)
                            ChatSwipeAction(
                              id: 'pin',
                              label: pinned ? l.chatSwipeUnpin : l.chatSwipePin,
                              icon: pinned ? AppIcons.pushPinSlashFill : AppIcons.pushPinFill,
                              color: const Color(0xFF1C1C20),
                              onTap: () => _act(_RowAction.pin, x.room),
                            ),
                        ],
                        end: [
                          ChatSwipeAction(
                            id: 'mute',
                            label: muted ? l.chatSwipeUnmute : l.chatSwipeMute,
                            icon: muted ? AppIcons.notificationsFill : AppIcons.bellSlashFill,
                            color: cs.primary,
                            onTap: () => _act(_RowAction.mute, x.room),
                          ),
                          ChatSwipeAction(
                            id: 'delete',
                            label: l.chatSwipeDelete,
                            icon: AppIcons.deleteFill,
                            color: cs.error,
                            onTap: () => _act(_RowAction.delete, x.room),
                          ),
                          ChatSwipeAction(
                            id: 'archive',
                            label: archived ? l.chatSwipeUnarchive : l.chatSwipeArchive,
                            icon: AppIcons.archiveFill,
                            color: cs.onSurfaceVariant,
                            onTap: () => _act(_RowAction.archive, x.room),
                          ),
                        ],
                        child: GestureDetector(
                          key: rowKey,
                          onLongPress: () =>
                              _selecting ? setState(() => _selected.add(id)) : _openMenu(x.room, tile(divider: false)),
                          child: tile(
                            divider: i < shown.length - 1,
                            onTap: () {
                              if (_selecting) {
                                setState(() => _selected.contains(id) ? _selected.remove(id) : _selected.add(id));
                                return;
                              }
                              context.push(Routes.chatFor(seller: seller, roomId: id));
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _RowAction { read, pin, mute, archive, select, delete }

/// Telegram'dagi "Arxiv" qatori: kulrang doira ichida arxiv belgisi, chatlar soni va o'qilmaganlar
/// (kulrang — arxiv chatlari ovozsizdek).
class _ArchiveRow extends StatelessWidget {
  const _ArchiveRow({required this.count, required this.unread, required this.onTap});

  final int count;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('chat-archive-row'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: ChatRoomTile.avatarRadius,
                backgroundColor: cs.onSurfaceVariant.withValues(alpha: 0.55),
                child: const Icon(AppIcons.archiveFill, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.chatArchiveTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      l.chatArchiveCount(count),
                      style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (unread > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    unread > 99 ? '99+' : '$unread',
                    style: theme.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tanlash rejimidagi pastki panel: O'qilgan · Ovozsiz · Arxiv · Qadash.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.selected, required this.onAction});

  final Set<String> selected;
  final void Function(_RowAction) onAction;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    Widget button(_RowAction a, String label, IconData icon) => Expanded(
      child: InkWell(
        key: ValueKey('chat-bulk-${a.name}'),
        onTap: () => onAction(a),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: cs.primary, size: 24),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: theme.textTheme.labelSmall?.copyWith(color: cs.primary)),
              ),
            ],
          ),
        ),
      ),
    );
    return Material(
      color: cs.surface,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: cs.outlineVariant, width: 0.6)),
          ),
          child: Row(
            children: [
              button(_RowAction.read, l.chatSwipeRead, AppIcons.envelopeOpen),
              button(_RowAction.mute, l.chatSwipeMute, AppIcons.bellSlash),
              button(_RowAction.archive, l.chatSwipeArchive, AppIcons.archive),
              button(_RowAction.pin, l.chatSwipePin, AppIcons.pushPin),
            ],
          ),
        ),
      ),
    );
  }
}

/// Qidiruv maydoni: oq "kapsula", tozalash tugmasi bilan.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: side);
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: l.chatSearchHint,
        isDense: true,
        fillColor: dark ? cs.surfaceContainerLow : cs.surfaceContainerHighest.withValues(alpha: 0.6),
        prefixIcon: Icon(AppIcons.search, size: 20, color: cs.onSurfaceVariant),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: l.commonReset,
                icon: const Icon(AppIcons.close, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
              ),
        border: border(),
        enabledBorder: dark ? border(BorderSide(color: cs.outlineVariant)) : border(),
        focusedBorder: border(BorderSide(color: cs.primary, width: 1.4)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

/// Yuklanmoqda: xona kartalari shaklidagi skelet.
class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Skeleton(width: 52, height: 52, radius: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: i.isEven ? 150 : 120, height: 13),
                  const SizedBox(height: 8),
                  Skeleton(width: i.isEven ? 210 : 180, height: 11),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bo'sh holatda ham pastga tortib yangilash ishlasin.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
