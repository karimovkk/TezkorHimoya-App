import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/call_system.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';

// Kiruvchi qo'ng'iroq amallari jiringlash sahifasidan TASHQARIDA: ilova bo'yi
// banner (`CallHost`), qulf ustidagi qatlam, Android bildirishnomasi
// (`IncomingCallListener`). Sahifaning o'zi o'z amallarini bajaradi.

GoRouter? _router() {
  final ctx = rootNavigatorKey.currentContext;
  return ctx == null ? null : GoRouter.maybeOf(ctx);
}

/// Router tepasida shu qo'ng'iroqning to'liq ekranli jiringlash sahifasi.
bool incomingScreenOnTop(String callId) {
  final router = _router();
  if (router == null) return false;
  try {
    final s = router.state;
    return s.uri.path == Routes.incomingCall && IncomingCall.fromJson(dict(s.extra)).callId == callId;
  } catch (_) {
    return false;
  }
}

/// Jiringlash sahifasi (tepada bo'lsa) yopiladi. Qo'ng'iroq ekrani ochilishidan
/// OLDIN chaqiriladi (keyin router tepasida qo'ng'iroq sahifasi bo'lardi).
void closeIncomingScreen(String callId) {
  final router = _router();
  if (router != null && incomingScreenOnTop(callId) && router.canPop()) router.pop();
}

/// To'liq ekranli jiringlash sahifasi (banner bosildi yoki bildirishnoma
/// orqali ochildi). Tizim qo'ng'iroq UI'si ko'rsatayotgan bo'lsa — yo'q.
void showIncomingScreen(WidgetRef ref, IncomingCall call) {
  final router = _router();
  if (router == null || ref.read(callSystemProvider).systemUiActive) return;
  ref.read(ringingCallProvider.notifier).markFullScreen(call.callId);
  if (incomingScreenOnTop(call.callId)) return;
  unawaited(router.push(Routes.incomingCall, extra: call.toPayload()));
}

/// "Rad etish" (banner, qulf ustidagi qatlam, bildirishnoma): jiringlash
/// to'xtaydi, rad etish backendga ketadi, sahifa (ochiq bo'lsa) yopiladi.
void declineIncoming(WidgetRef ref, IncomingCall call) {
  ref.read(incomingRingProvider(call).notifier).decline();
  closeIncomingScreen(call.callId);
}

/// "Qabul qilish" (banner, qulf ustidagi qatlam, bildirishnoma): ohang darhol
/// to'xtaydi, join-token olinadi, jiringlash sahifasi (ochiq bo'lsa) yopiladi
/// va qo'ng'iroq ochiladi ([instant] — animatsiyasiz). null — qabul qilib
/// bo'lmadi: jiringlash davom etadi, sababi `RingState.error` da.
Future<CallSession?> answerIncoming(WidgetRef ref, IncomingCall call, {bool instant = false}) async {
  final calls = ref.read(activeCallProvider.notifier);
  final session = await ref.read(incomingRingProvider(call).notifier).accept();
  if (session == null) return null;
  closeIncomingScreen(call.callId);
  unawaited(calls.open(session, instant: instant));
  return session;
}
