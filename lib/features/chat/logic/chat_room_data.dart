import 'package:tezkor_himoya_app/core/network/ws_client.dart';

import '../data/models/chat_call.dart';
import 'chat_entry.dart';
import 'chat_notice.dart';

/// Ochiq xonaning holati (ekran uchun).
class ChatRoomData {
  const ChatRoomData({
    required this.entries,
    required this.connection,
    required this.finished,
    this.incomingCall,
    this.notice,
    this.typing = const [],
  });

  /// Vaqt bo'yicha saralangan tasma (eski → yangi).
  final List<ChatEntry> entries;

  /// Xona socketi holati (sarlavhadagi "Ulanmoqda…").
  final WsStatus connection;

  /// 409 olindi: chat yakunlangan, yangi xabar, fayl va qo'ng'iroq yo'q.
  final bool finished;

  /// Boshqa ishtirokchi boshlagan, hali davom etayotgan qo'ng'iroq.
  final ChatCall? incomingCall;

  /// Oxirgi bir martalik xabar.
  final ChatNotice? notice;

  /// Hozir yozayotgan suhbatdoshlar ismi (MD 2026-11-26 §8; men kirmayman, '' — ism noma'lum).
  final List<String> typing;

  bool get isEmpty => !entries.any((e) => e is MessageEntry || e is CallLineEntry);
}
