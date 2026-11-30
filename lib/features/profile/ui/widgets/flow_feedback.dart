import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

import 'package:tezkor_himoya_app/features/profile/logic/flow_result.dart';
import 'package:tezkor_himoya_app/features/profile/ui/widgets/code_issue_text.dart';

/// Oqim natijasini qisqa xabar bilan ko'rsatadi: [done] — muvaffaqiyat
/// matni (null — hech narsa), xato — uning matni.
void showFlowResult(BuildContext context, FlowResult result, {String? done}) {
  if (!context.mounted) return;
  switch (result) {
    case FlowDone():
      if (done != null) showSnack(context, done);
    case FlowToast(:final issue):
      showSnack(context, codeIssueText(context, issue));
    case FlowQuiet():
      break;
  }
}

/// [pending] natijasini kutib [showFlowResult] qiladi, lekin [ScaffoldMessenger]
/// kutishdan OLDIN olinadi: muvaffaqiyatda oqim boshlang'ich ko'rinishga
/// qaytadi va chaqirgan panel yopiladi, [done] xabari esa baribir chiqadi
/// (web `notify.success`). Xato bo'lsa panel joyida qoladi; ekran yopilgan
/// bo'lsa xato xabari chiqmaydi.
Future<void> awaitFlowResult(BuildContext context, Future<FlowResult> pending, {String? done}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final result = await pending;
  if (result is FlowDone) {
    if (done == null || done.isEmpty || messenger == null || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  } else if (context.mounted) {
    showFlowResult(context, result);
  }
}
