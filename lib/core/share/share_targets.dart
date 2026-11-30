import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

/// Fayl qayerga boradi.
enum ShareTarget { scans, files, chat }

/// "Qayerga saqlaymiz?" oynasi (2026-11-26): «Skanerlarimga» ([onScans] berilsa), «Fayllarimga» (advokat/yurist,
/// "Fayllarim" ochiq bo'lsa) va «Mijozga yuborish (chat)» / mijozda «Chatga yuborish». Fayllar/chat tanlansa —
/// fayl [shareOutboxProvider] ga qo'yiladi va o'sha sahifa ochiladi ([navigate] false — faqat tanlov qaytadi, fayl
/// va sahifani chaqiruvchi o'zi boshqaradi). Tanlov qaytadi (null — yopildi).
Future<ShareTarget?> showShareTargets(
  BuildContext context,
  WidgetRef ref,
  List<OutboxFile> files, {
  Future<void> Function()? onScans,
  String? title,
  bool navigate = true,
}) async {
  final l = AppLocalizations.of(context);
  final session = ref.read(sessionProvider);
  bool can(String path) => appRedirect(session: session, consentRequired: false, path: path) == null;
  final seller = session.isSeller;
  final chats = seller ? Routes.sellerChats : Routes.clientChats;
  final canFiles = seller && can(Routes.sellerFiles);
  final canChat = can(chats);
  final choice = await showSelectSheet<ShareTarget>(
    context,
    title: title ?? l.shareTargetTitle,
    options: [
      if (onScans != null)
        SelectOption(
          value: ShareTarget.scans,
          label: l.shareTargetScans,
          subtitle: l.shareTargetScansHint,
          icon: AppIcons.scan,
        ),
      if (canFiles)
        SelectOption(
          value: ShareTarget.files,
          label: l.shareTargetFiles,
          subtitle: l.shareTargetFilesHint,
          icon: AppIcons.folder,
        ),
      if (canChat)
        SelectOption(
          value: ShareTarget.chat,
          label: seller ? l.shareTargetChatSeller : l.shareTargetChatClient,
          subtitle: l.shareTargetChatHint,
          icon: AppIcons.chat,
        ),
    ],
  );
  if (choice == null || !context.mounted) return choice;
  if (!navigate && choice != ShareTarget.scans) return choice;
  switch (choice) {
    case ShareTarget.scans:
      await onScans?.call();
    case ShareTarget.files:
      ref.read(shareOutboxProvider.notifier).put(files);
      openRoute(context, Routes.sellerFiles);
    case ShareTarget.chat:
      ref.read(shareOutboxProvider.notifier).put(files);
      openRoute(context, chats);
  }
  return choice;
}
