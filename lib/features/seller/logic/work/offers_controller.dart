import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_events.dart';

/// Yangi buyurtma takliflari (`GET /orders`, ochiqlari). Marketplace
/// hodisalarida va qayta ulanishda yangilanadi.
///
/// Web: `app/[locale]/portal/advocate/opportunities/page.tsx`,
/// `components/portal/OrderActions.tsx`.
final offersProvider = AsyncNotifierProvider.autoDispose<OffersController, OffersState>(OffersController.new);

/// Xato bo'lsa ham javob holatiga aylanmaydigan kodlar (web `OrderActions`) —
/// [answerErrorCodes] ning eski nomi.
const offerErrorCodes = answerErrorCodes;

class OffersController extends AsyncNotifier<OffersState> {
  Timer? _later;
  StreamSubscription<Map<String, dynamic>>? _events;
  StreamSubscription<void>? _reconnects;

  OffersRepository get _repo => ref.read(offersRepositoryProvider);

  @override
  Future<OffersState> build() async {
    ref.onDispose(() {
      _later?.cancel();
      _events?.cancel();
      _reconnects?.cancel();
    });
    final socket = ref.read(userSocketProvider);
    _events = socket.events.listen((ev) {
      if (WorkEvents.isMarketplace(ev)) _refreshSoon();
    });
    _reconnects = socket.reconnected.listen((_) => _refreshSoon());
    return OffersState(items: await _repo.open());
  }

  void _refreshSoon() {
    _later?.cancel();
    _later = Timer(const Duration(milliseconds: 600), () => unawaited(refresh().catchError((_) {})));
  }

  /// Qayta o'qish. Ro'yxat ko'rinib turgan bo'lsa, xato tashlanadi.
  Future<void> refresh() async {
    try {
      final items = await _repo.open();
      if (!ref.mounted) return;
      final prev = state.value;
      final answers = ref.read(answerProvider);
      state = AsyncData(
        prev == null
            ? OffersState(items: items)
            : prev.copyWith(items: _keepAnswered(items, prev, answers), outcomes: _current(items, prev, answers)),
      );
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Qabul qilish. Natija holati qaytadi (403 — null, sababi [OffersState.forbidden]
  /// da); boshqa xatolar tashlanadi. Javobning o'zi — umumiy [answerProvider]
  /// (bosh sahifa va buyurtma sahifasi bilan bitta qoida).
  Future<OfferOutcome?> accept(String orderId) =>
      _answer(orderId, ref.read(answerProvider.notifier).accept(orderId, deadline: _deadlineOf(orderId)));

  /// Rad etish (`other` uchun izoh majburiy — UI tekshiradi).
  Future<OfferOutcome?> decline(String orderId, {required String reasonCode, String note = ''}) => _answer(
    orderId,
    ref
        .read(answerProvider.notifier)
        .decline(orderId, reasonCode: reasonCode, note: note, deadline: _deadlineOf(orderId)),
  );

  /// Taklifning hozirgi javob muddati (natija shu muddatga bog'lanadi).
  DateTime? _deadlineOf(String id) => state.value?.items.where((o) => o.id == id).firstOrNull?.deadlineAt;

  Future<OfferOutcome?> _answer(String id, Future<AnswerOutcome> answer) async {
    final answers = ref.read(answerProvider.notifier);
    final outcome = await answer;
    if (outcome == AnswerOutcome.forbidden) {
      final s = state.value;
      final e = answers.errorOf(id);
      if (ref.mounted && s != null && e != null) state = AsyncData(s.copyWith(forbidden: {...s.forbidden, id: e}));
      return null;
    }
    final o = offerOutcomeOf(outcome)!;
    _mark(id, o);
    return o;
  }

  /// Javob berilgan taklif serverdagi ochiq ro'yxatdan chiqadi (holati
  /// `accepted`/`declined` bo'ladi), lekin taklif sahifasida natija belgisi
  /// va "Buyurtmani ochish" tugmasi ko'rinib turishi kerak (web
  /// `OrderActions` `done`). Shuning uchun qabul qilingan, rad etilgan va
  /// muddati o'tganlari saqlanadi — taklif sahifasidan ham, qaror kartasidan
  /// ham (umumiy [answerProvider]) berilgan javob bir xil; boshqasi
  /// olganlari (`taken`) qaytarilmaydi. Navbatda (bosh sahifa, "Yangi")
  /// ular faqat [answeredGrace] davomida turadi (`buildAnswerQueue`).
  static List<OpenOffer> _keepAnswered(List<OpenOffer> fresh, OffersState prev, AnswerState answers) {
    final ids = {for (final o in fresh) o.id};
    final kept = prev.items.where((o) {
      if (ids.contains(o.id)) return false;
      final shared = answers.outcomeOf(o.id, deadline: o.deadlineAt);
      final outcome = prev.outcomes[o.id] ?? (shared == null ? null : offerOutcomeOf(shared));
      return outcome != null && outcome != OfferOutcome.taken;
    }).toList();
    return kept.isEmpty ? fresh : OffersRepository.byDeadline([...fresh, ...kept]);
  }

  /// Ro'yxatga YANGI muddat bilan qaytgan taklifning eski natijasi
  /// tashlanadi (qaytadan javob kutyapti); qolganlari saqlanadi.
  static Map<String, OfferOutcome> _current(List<OpenOffer> fresh, OffersState prev, AnswerState answers) {
    if (prev.outcomes.isEmpty) return prev.outcomes;
    final stale = {
      for (final o in fresh)
        if (prev.outcomes.containsKey(o.id) && answers.isStale(o.id, o.deadlineAt)) o.id,
    };
    if (stale.isEmpty) return prev.outcomes;
    return {
      for (final e in prev.outcomes.entries)
        if (!stale.contains(e.key)) e.key: e.value,
    };
  }

  void _mark(String id, OfferOutcome outcome) {
    final s = state.value;
    if (!ref.mounted || s == null) return;
    state = AsyncData(s.copyWith(outcomes: {...s.outcomes, id: outcome}));
  }
}
