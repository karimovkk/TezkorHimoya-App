import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

/// Tajriba tekshiruvining jonli hodisasi (web `live.reviewed` / `live.chat`):
/// [kind] — `reviewed` (operator qaror qildi) yoki `review_chat_opened`
/// (tekshiruvchi chat ochdi); [seq] — har hodisa alohida.
typedef ExperienceLive = ({String kind, int seq});

final _events = RegExp(r'^marketplace\.experience_(reviewed|review_chat_opened)$');

/// `/ws/users/me` dagi tajriba qarorlari — sahifa ochiq turganda qisqa xabar
/// uchun (ro'yxatni [experienceProvider] o'zi qayta o'qiydi). Bitta sahifada
/// ikkala tur bor, shuning uchun `experience_kind` bo'yicha ajratilmaydi.
final experienceLiveProvider = StreamProvider.autoDispose<ExperienceLive>((ref) {
  var seq = 0;
  return ref
      .watch(userSocketProvider)
      .on('marketplace.experience_')
      .map((e) => _events.firstMatch(str(e['event'])))
      .where((m) => m != null)
      .map((m) => (kind: m!.group(1)!, seq: ++seq));
});
