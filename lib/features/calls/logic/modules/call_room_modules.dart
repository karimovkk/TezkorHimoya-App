import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_chat.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_host_tools.dart';

/// Qo'ng'iroq modullari — qolgan vaqt ([callClockProvider]: ogohlantirish,
/// Live Activity sanog'i), ichki chat ([callChatProvider]: xabarlar va
/// o'qilmaganlar) va tashkilotchi amallari ([callHostToolsProvider]) — bitta tinglovchi bilan
/// qo'ng'iroq davomida tirik turadi.
///
/// Qo'ng'iroq ekrani buni tinglaydi; qo'ng'iroq kichraytirilganda ham
/// ishlashi uchun qo'ng'iroq saqlovchisi (`callKeeperProvider`) ham tinglashi
/// kerak: `ref.listen(callRoomModulesProvider(call.session), (_, _) {});`.
final callRoomModulesProvider = Provider.autoDispose.family<void, CallSession>((ref, session) {
  ref.listen(callClockProvider(session), (_, _) {});
  ref.listen(callChatProvider(session), (_, _) {});
  ref.listen(callHostToolsProvider(session), (_, _) {});
});
