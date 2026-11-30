import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import '../../logic/chat_room_settings.dart';
import '../../logic/chat_rooms_controller.dart';

/// "⋮" oynasining qo'shimcha bandi (masalan, 3-to'lqinda "TH AI'dan so'rash"):
/// oynaning boshida, bosilganda [onSelected].
class ChatRoomMenuItem {
  const ChatRoomMenuItem({required this.label, required this.icon, required this.onSelected, this.subtitle});

  final String label;
  final IconData icon;
  final String? subtitle;
  final VoidCallback onSelected;
}

/// Avtomatik o'chirish muddati nomi: "O'chiq", "24 soat", "7 kun", "30 kun".
String chatAutoDeleteLabel(AppLocalizations l, int hours) => switch (hours) {
  24 => l.chatToolsTtl24h,
  168 => l.chatToolsTtl7d,
  720 => l.chatToolsTtl30d,
  _ => l.chatToolsTtlOff,
};

/// Saqlangach qisqa xabar: "Xabarlar 24 soatdan keyin o'chadi" / "… o'chirildi".
String chatAutoDeleteDone(AppLocalizations l, int hours) => switch (hours) {
  24 => l.chatToolsTtl24hDone,
  168 => l.chatToolsTtl7dDone,
  720 => l.chatToolsTtl30dDone,
  _ => l.chatToolsTtlOffDone,
};

/// Xona sarlavhasidagi "⋮" (web `SecureChat` menyusi) — pastki tanlash oynasi:
/// - "Avtomatik o'chirish" (ostida joriy muddat) → O'chiq / 24 soat / 7 kun /
///   30 kun (`PATCH .../settings`); darhol ko'rinadi, saqlanmasa qaytadi;
/// - "Chatni o'chirish" (qizil) → tasdiq oynasi ("30 kun arxivda saqlanadi") →
///   `DELETE /secure-chats/{id}`; o'chgach ro'yxatdan olinadi va chat yopiladi.
/// Backend rad etgan (403) band yashiriladi; ikkalasi ham rad etilgan bo'lsa
/// (va [extra] bo'sh) — tugma chizilmaydi.
class ChatRoomMenuButton extends ConsumerWidget {
  const ChatRoomMenuButton({super.key, required this.roomId, this.extra = const []});

  final String roomId;
  final List<ChatRoomMenuItem> extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final hidden = ref.watch(chatRoomSettingsProvider(roomId).select((s) => s.menuHidden));
    if (hidden && extra.isEmpty) return const SizedBox.shrink();
    return IconButton(
      key: const ValueKey('chat-room-menu'),
      tooltip: l.chatToolsMenu,
      style: IconButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary),
      onPressed: () => unawaited(openChatRoomMenu(context, ref, roomId: roomId, extra: extra)),
      icon: const Icon(AppIcons.moreVertical),
    );
  }
}

enum _MenuAction { autoDelete, delete }

/// "⋮" oynasini ochadi (tugmasiz ham chaqirish mumkin).
Future<void> openChatRoomMenu(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
  List<ChatRoomMenuItem> extra = const [],
}) async {
  final l = AppLocalizations.of(context);
  final provider = chatRoomSettingsProvider(roomId);
  final settings = ref.read(provider.notifier);
  // Joriy muddat ro'yxat qatorida bo'lmasa — tafsilotdan (oyna ochilayotganda).
  final current = settings.loadCurrent();
  final s = ref.read(provider);
  final picked = await showSelectSheet<Object>(
    context,
    title: l.chatToolsMenu,
    options: [
      for (final (i, e) in extra.indexed)
        SelectOption<Object>(value: i, label: e.label, subtitle: e.subtitle, icon: e.icon),
      if (!s.ttlRefused)
        SelectOption<Object>(
          value: _MenuAction.autoDelete,
          label: l.chatToolsAutoDelete,
          subtitle: chatAutoDeleteLabel(l, s.hours),
          icon: AppIcons.timer,
        ),
      if (!s.deleteRefused)
        SelectOption<Object>(
          value: _MenuAction.delete,
          label: l.chatToolsDelete,
          icon: AppIcons.delete,
          destructive: true,
        ),
    ],
  );
  if (picked == null || !context.mounted) return;
  if (picked is int) {
    if (picked >= 0 && picked < extra.length) extra[picked].onSelected();
    return;
  }
  switch (picked as _MenuAction) {
    case _MenuAction.autoDelete:
      await current;
      if (!context.mounted) return;
      await _pickAutoDelete(context, ref, roomId);
    case _MenuAction.delete:
      await _confirmDelete(context, ref, roomId);
  }
}

Future<void> _pickAutoDelete(BuildContext context, WidgetRef ref, String roomId) async {
  final l = AppLocalizations.of(context);
  final provider = chatRoomSettingsProvider(roomId);
  final now = ref.read(provider).hours;
  final hours = await showSelectSheet<int>(
    context,
    title: l.chatToolsAutoDelete,
    selected: now,
    options: [
      for (final h in chatAutoDeleteOptions)
        SelectOption(value: h, label: chatAutoDeleteLabel(l, h), icon: h == 0 ? AppIcons.timerOff : AppIcons.timer),
    ],
  );
  if (hours == null || hours == now || !context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final result = await ref.read(provider.notifier).setAutoDelete(hours);
  final text = result == ChatSettingResult.saved ? chatAutoDeleteDone(l, hours) : l.chatToolsSettingsFailed;
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String roomId) async {
  final l = AppLocalizations.of(context);
  final rooms = ref.read(chatRoomsProvider.notifier);
  final isClient = ref.read(sessionProvider).isClient;
  final router = GoRouter.maybeOf(context);
  final navigator = Navigator.of(context);
  final deleted = await showActionSheet<bool>(
    context,
    enableDrag: false,
    builder: (_) => _DeleteChatSheet(roomId: roomId),
  );
  if (deleted != true || !context.mounted) return;
  showSnack(context, l.chatToolsDeleted);
  // Avval chat yopiladi, keyin ro'yxatdan olinadi (sarlavha "yo'q xona"ga o'tib qolmasin).
  final popped = await navigator.maybePop();
  if (!popped) router?.go(isClient ? Routes.clientChats : Routes.sellerChats);
  rooms.dropRoom(roomId);
}

/// Ro'yxatdan (bosib turish menyusi yoki surish) chatni o'chirish: o'sha qizil tasdiq oynasi;
/// o'chirilsa — ro'yxatdan olinadi va qisqa xabar. Backend rad etgan xonada ([deleteRefused]) — false.
Future<bool> confirmChatDeleteFromList(BuildContext context, WidgetRef ref, String roomId) async {
  final l = AppLocalizations.of(context);
  final rooms = ref.read(chatRoomsProvider.notifier);
  if (ref.read(chatRoomSettingsProvider(roomId)).deleteRefused) {
    showSnack(context, l.chatToolsDeleteFailed);
    return false;
  }
  final deleted = await showActionSheet<bool>(
    context,
    enableDrag: false,
    builder: (_) => _DeleteChatSheet(roomId: roomId),
  );
  if (deleted != true || !context.mounted) return false;
  showSnack(context, l.chatToolsDeleted);
  rooms.dropRoom(roomId);
  return true;
}

/// "Chatni o'chirasizmi?" — qizil tasdiq; so'rov ketayotganda oyna yopilmaydi,
/// xato oynaning ichida. 403 — oyna yopiladi, band menyudan olinadi.
class _DeleteChatSheet extends ConsumerStatefulWidget {
  const _DeleteChatSheet({required this.roomId});

  final String roomId;

  @override
  ConsumerState<_DeleteChatSheet> createState() => _DeleteChatSheetState();
}

class _DeleteChatSheetState extends ConsumerState<_DeleteChatSheet> {
  bool _busy = false;
  String _error = '';

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = '';
    });
    final result = await ref.read(chatRoomSettingsProvider(widget.roomId).notifier).deleteRoom();
    if (!mounted) return;
    switch (result) {
      case ChatSettingResult.saved:
        Navigator.of(context).pop(true);
      case ChatSettingResult.refused:
        final messenger = ScaffoldMessenger.maybeOf(context);
        Navigator.of(context).pop(false);
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l.chatToolsDeleteFailed)));
      case ChatSettingResult.failed:
        setState(() {
          _busy = false;
          _error = l.chatToolsDeleteFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ActionSheet(
      icon: AppIcons.duoWarning,
      danger: true,
      title: l.chatToolsDeleteTitle,
      lead: l.chatToolsDeleteText,
      error: _error,
      busy: _busy,
      canPop: !_busy,
      confirmLabel: l.chatToolsDelete,
      onConfirm: () => unawaited(_delete()),
      cancelLabel: l.commonBack,
      onCancel: () => Navigator.of(context).pop(false),
    );
  }
}
