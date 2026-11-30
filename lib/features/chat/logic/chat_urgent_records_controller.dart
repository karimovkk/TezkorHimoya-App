import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/chat_repository.dart';
import '../data/models/chat_urgent_record.dart';
import 'chat_access.dart';

/// Kimning yozuvlari o'qiladi (foydalanuvchi almashsa, ombor qaytadan quriladi).
typedef UrgentRecordsScope = ({String userId, bool mine, bool assigned});

/// Xona id'si → Tezkor advokat yozuvi (web `messenger/rooms.ts` `records`).
/// Ro'yxatdagi tur ("Tezkor advokat"), xizmat va ish raqami, xona
/// sarlavhasi va "chatni yakunlash" shu bog'lanishga tayanadi.
///
/// - Mijoz: `GET /urgent-advokat/requests/me`. Advokat/yurist:
///   `GET /urgent-advokat/requests/assigned` — faqat rol siyosatida
///   `urgent_jobs` ochiq bo'lsa (yopiq sahifaning API'si chaqirilmaydi).
/// - Ixtiyoriy: xato bo'lsa xonalar yozuvsiz ishlayveradi.
/// - Xonalar ro'yxati qayta o'qilganda ([reload]: pastga tortish, qayta
///   ulanish, yangi xona) va `urgent_advokat.*` hodisalarida yangilanadi.
final chatUrgentRecordsProvider =
    AsyncNotifierProvider<ChatUrgentRecordsController, Map<String, ChatUrgentRecord>>(ChatUrgentRecordsController.new);

/// Sessiya bo'yicha qaysi ro'yxat o'qiladi.
UrgentRecordsScope urgentRecordsScopeOf(SessionState s) {
  final u = s.user;
  if (!s.isSignedIn || u == null || !chatAllowedFor(s)) return (userId: '', mine: false, assigned: false);
  if (u.isClient) return (userId: u.id, mine: true, assigned: false);
  if (u.isSeller) return (userId: u.id, mine: false, assigned: !s.policy.hides(PageIds.urgentJobs));
  return (userId: u.id, mine: false, assigned: false);
}

class ChatUrgentRecordsController extends AsyncNotifier<Map<String, ChatUrgentRecord>> {
  UrgentRecordsScope _scope = (userId: '', mine: false, assigned: false);
  Timer? _timer;
  int _seq = 0;

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  bool get _active => _scope.mine || _scope.assigned;

  @override
  Future<Map<String, ChatUrgentRecord>> build() async {
    _scope = ref.watch(sessionProvider.select(urgentRecordsScopeOf));
    _timer?.cancel();
    if (!_active) return const {};
    final events = ref.watch(userSocketProvider).on('urgent_advokat.').listen((_) => _schedule());
    ref.onDispose(() {
      events.cancel();
      _timer?.cancel();
    });
    final mine = ++_seq;
    final records = await _repo.urgentRecords(mine: _scope.mine, assigned: _scope.assigned);
    // Kech qolgan javob yangisini bosib ketmasin.
    if (mine != _seq && state.value != null) return state.value!;
    return records;
  }

  /// Ro'yxatni qayta o'qiydi (xatolar yozuvlarni o'chirmaydi).
  Future<void> reload() async {
    if (!_active) return;
    final mine = ++_seq;
    final records = await _repo.urgentRecords(mine: _scope.mine, assigned: _scope.assigned);
    if (!ref.mounted || mine != _seq) return;
    state = AsyncData(records);
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 600), () => unawaited(reload()));
  }
}
