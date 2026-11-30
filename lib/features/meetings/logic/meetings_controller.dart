import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';

/// Uchrashuvlar ro'yxati holati.
class MeetingsState {
  const MeetingsState({this.items = const [], this.missing = false});

  /// Backendda `/calls/invited` yo'q (404/405/501) — "hozircha mavjud emas"
  /// (xato emas, web kabi).
  const MeetingsState.missing() : items = const [], missing = true;

  /// Hammasi (rad etgan va chiqarilganlarim ham — tarix uchun).
  final List<MeetingItem> items;
  final bool missing;
}

/// Vaqt manbai (testlarda soxta soat).
final meetingsClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Men tashkil qilgan yoki taklif qilingan uchrashuvlar (`GET /calls/invited`).
///
/// Yangilanish (web `MeetingLauncher`): har `call.*` hodisasidan
/// [MeetingRules.eventDelay] (400 ms) keyin (ketma-ket hodisalar bitta
/// o'qishga birlashadi), socket qayta ulanganda va eng yaqin rejalashtirilgan
/// uchrashuv boshlanishidan [MeetingRules.recheckDelay] (1,5 s) keyin (24
/// soat ichida bo'lsa). Davriy so'rash yo'q. 404/405/501 — "mavjud emas".
final meetingsProvider = AsyncNotifierProvider.autoDispose<MeetingsController, MeetingsState>(MeetingsController.new);

/// Bo'lim backendda yo'q deb hisoblanadigan xato.
bool meetingsMissing(Object? e) => e is ApiError && (e.status == 404 || e.status == 405 || e.status == 501);

class MeetingsController extends AsyncNotifier<MeetingsState> {
  Timer? _soon;
  Timer? _recheck;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  @override
  Future<MeetingsState> build() async {
    ref.onDispose(() {
      _soon?.cancel();
      _recheck?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.on('call.').listen((_) => _refreshSoon());
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    final s = await _load();
    _schedule(s.items);
    return s;
  }

  Future<MeetingsState> _load() async {
    try {
      return MeetingsState(items: await ref.read(meetingsRepositoryProvider).list());
    } catch (e) {
      if (meetingsMissing(e)) return const MeetingsState.missing();
      rethrow;
    }
  }

  void _refreshSoon() {
    _soon?.cancel();
    _soon = Timer(MeetingRules.eventDelay, () {
      _soon = null;
      unawaited(refresh().catchError((_) {}));
    });
  }

  /// Eng yaqin rejalashtirilgan uchrashuv boshlanganda qayta o'qish.
  void _schedule(List<MeetingItem> items) {
    _recheck?.cancel();
    _recheck = null;
    final now = ref.read(meetingsClockProvider)();
    final at = MeetingRules.nextRecheck(items, now);
    if (at == null) return;
    _recheck = Timer(at.difference(now), () {
      _recheck = null;
      unawaited(refresh().catchError((_) {}));
    });
  }

  /// Qayta o'qish. Ro'yxat ko'rinib turgan bo'lsa, xato tashlanadi (ekran
  /// qisqa xabar ko'rsatadi, ro'yxat qoladi).
  Future<void> refresh() async {
    try {
      final next = await _load();
      if (!ref.mounted) return;
      state = AsyncData(next);
      _schedule(next.items);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }
}

/// Tashkilotchilik backendda rad etilgan (yaratish 403) — «Yangi uchrashuv»
/// shu sessiyada ko'rsatilmaydi (web `hostRefused`).
final meetingHostRefusedProvider = NotifierProvider<MeetingHostRefused, bool>(MeetingHostRefused.new);

class MeetingHostRefused extends Notifier<bool> {
  @override
  bool build() {
    // Hisob almashsa — qaytadan.
    ref.watch(sessionProvider.select((s) => s.user?.id));
    return false;
  }

  void refuse() => state = true;
}
