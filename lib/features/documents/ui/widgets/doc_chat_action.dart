import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/documents/logic/doc_request_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_request_state.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_feedback.dart';

/// Hujjat chatini ochadi: `GET …/chat` dan xona olinadi va xavfsiz chat
/// ochiladi; advokat ishni olmaguncha — "advokat ishni olgach…" xabari.
Future<void> openDocRequestChat(BuildContext context, WidgetRef ref, String requestId) async {
  final l = AppLocalizations.of(context);
  try {
    final room = await ref.read(docRequestProvider(requestId).notifier).chatRoom();
    if (!context.mounted) return;
    if (room == null) {
      showSnack(context, l.documentsChatNotYet);
    } else {
      await context.push(Routes.clientChat(room));
    }
  } catch (e) {
    if (context.mounted) showDocError(context, l.documentsChatLoadError, e);
  }
}

/// "Advokat bilan chat" — to'liq enli tugma ([kind]: advokat ishlayotganda —
/// asosiy amal, ko'k). Xona olinayotganda belgi o'rnida aylana.
class DocChatAction extends ConsumerWidget {
  const DocChatAction({super.key, required this.requestId, required this.busy, this.kind = WideButtonKind.primary});

  final String requestId;
  final DocBusy busy;
  final WideButtonKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return WideButton(
      label: l.documentsChatOpen,
      icon: AppIcons.chat,
      kind: kind,
      busy: busy == DocBusy.chat,
      onPressed: busy == DocBusy.none ? () => openDocRequestChat(context, ref, requestId) : null,
    );
  }
}
