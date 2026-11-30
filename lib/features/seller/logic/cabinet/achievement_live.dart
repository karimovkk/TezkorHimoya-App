import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

/// Yutuq tekshiruvining jonli hodisasi (web `live.*` xabarlari): qaysi
/// bosqich ([kind]: `ai_analysis_completed` — dastur tekshirdi, `reviewed` —
/// operator qaror qildi, `review_chat_opened` — tekshiruvchi chat ochdi) va
/// tartib raqami ([seq] — bir xil hodisa ketma-ket kelsa ham har biri alohida).
typedef AchievementLive = ({String kind, int seq});

final _events = RegExp(r'^marketplace\.achievement_(ai_analysis_completed|reviewed|review_chat_opened)$');

/// `/ws/users/me` dagi yutuq hodisalari — sahifa ochiq turganda qisqa xabar
/// uchun (ro'yxatni [achievementsProvider] o'zi qayta o'qiydi).
final achievementLiveProvider = StreamProvider.autoDispose<AchievementLive>((ref) {
  var seq = 0;
  return ref
      .watch(userSocketProvider)
      .on('marketplace.achievement_')
      .map((e) => _events.firstMatch(str(e['event'])))
      .where((m) => m != null)
      .map((m) => (kind: m!.group(1)!, seq: ++seq));
});
