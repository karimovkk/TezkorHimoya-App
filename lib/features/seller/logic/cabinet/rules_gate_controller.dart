import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_rule.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Umumiy qoidalar darvozasi (web `rulesGate.ts`): sotuvchi hali qabul
/// qilmagan xizmat qoidalari (`GET /marketplace/service-rules`, `service_id`
/// siz). Darvoza yopiq — biror qoida qabul qilinmagan: xizmatni yoqishdan
/// oldin qoidalar oynasi ochiladi, "Xizmatlarim" tepasida bitta qator turadi.
///
/// `marketplace.rule*` hodisasida va socket qayta ulanganda qayta o'qiladi.
/// 401/403 — darvoza bu hisob uchun yo'q (qator chiqmaydi).
final rulesGateProvider = AsyncNotifierProvider.autoDispose<RulesGateController, RulesGateState>(
  RulesGateController.new,
);

/// Kutilayotgan (qabul qilinmagan) qoidalar soni — bosh sahifa kartasi va
/// tab nishoni uchun (3-to'lqin). Yuklanmagan yoki xato — 0.
final pendingRulesCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(rulesGateProvider.select((v) => v.value?.pending.length ?? 0)),
);

/// Darvoza holati.
class RulesGateState {
  const RulesGateState({
    required this.rules,
    required this.allAccepted,
    this.accepting = const {},
    this.errors = const {},
    this.acceptedAny = false,
  });

  /// Tartib: qabul qilinmaganlar (kuchga kirish vaqti bo'yicha), keyin
  /// qabul qilinganlar. Qabul qilingan qoida o'z joyida qoladi (oyna sakramaydi).
  final List<ServiceRule> rules;

  /// Server aytgan (yoki qabullardan keyin hisoblangan) "hammasi qabul qilingan".
  final bool allAccepted;

  /// Hozir qabul qilinayotgan qoidalar.
  final Set<String> accepting;

  /// Qabul qilib bo'lmagan qoidalar → xato.
  final Map<String, Object> errors;

  /// Kamida bitta qoida qabul qilindi (xizmatlar ro'yxati qayta o'qilishi kerak).
  final bool acceptedAny;

  List<ServiceRule> get pending => rules.where((r) => !r.accepted).toList();

  /// Darvoza yopiq — qabul qilinmagan qoida bor: xizmatni yoqishdan oldin
  /// qoidalar oynasi ochiladi.
  bool get closed => pending.isNotEmpty;

  RulesGateState copyWith({
    List<ServiceRule>? rules,
    bool? allAccepted,
    Set<String>? accepting,
    Map<String, Object>? errors,
    bool? acceptedAny,
  }) => RulesGateState(
    rules: rules ?? this.rules,
    allAccepted: allAccepted ?? this.allAccepted,
    accepting: accepting ?? this.accepting,
    errors: errors ?? this.errors,
    acceptedAny: acceptedAny ?? this.acceptedAny,
  );

  /// Xizmat uchun to'sqinlik qilayotgan qoidalar tartibi (qoidalar oynasida
  /// birinchi turadi): avval shu xizmatniki, keyin uning toifasiniki, oxirida
  /// umumiylari.
  List<String> focusFor({required String serviceId, required String categoryId}) {
    int rank(ServiceRule r) {
      if (r.serviceId.isNotEmpty) return r.serviceId == serviceId ? 0 : 3;
      if (r.categoryId.isNotEmpty) return r.categoryId == categoryId ? 1 : 3;
      return 2;
    }

    final list = pending.where((r) => rank(r) < 3).toList()..sort((a, b) => rank(a).compareTo(rank(b)));
    return [for (final r in list) r.id];
  }
}

class RulesGateController extends AsyncNotifier<RulesGateState> {
  Timer? _debounce;

  @override
  Future<RulesGateState> build() async {
    StreamSubscription<Object?>? events;
    StreamSubscription<Object?>? resync;
    try {
      final socket = ref.read(userSocketProvider);
      events = socket.on('marketplace.rule').listen((_) => _reloadSoon());
      resync = socket.reconnected.listen((_) => _reloadSoon());
    } catch (_) {
      // Socket yo'q (masalan, sinov muhiti) — darvoza faqat so'rov bilan yangilanadi.
    }
    ref.onDispose(() {
      events?.cancel();
      resync?.cancel();
      _debounce?.cancel();
    });
    final result = await ref.read(sellerServicesRepositoryProvider).serviceRules('');
    return RulesGateState(rules: orderGate(result.items), allAccepted: result.allAccepted);
  }

  /// Web `byEffective`: qabul qilinmaganlar oldin; ichida — kuchga kirish
  /// vaqti, keyin nom bo'yicha.
  static List<ServiceRule> orderGate(List<ServiceRule> rules) {
    int time(ServiceRule r) => r.effectiveAt?.millisecondsSinceEpoch ?? 0;
    int byTime(ServiceRule a, ServiceRule b) {
      final t = time(a).compareTo(time(b));
      return t != 0 ? t : a.label.compareTo(b.label);
    }

    return [
      ...rules.where((r) => !r.accepted).toList()..sort(byTime),
      ...rules.where((r) => r.accepted).toList()..sort(byTime),
    ];
  }

  void _reloadSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (ref.mounted) ref.invalidateSelf();
    });
  }

  /// Qayta o'qiydi (xato chaqiruvchiga tashlanmaydi — holatda qoladi).
  Future<void> refresh() async {
    if (!ref.mounted) return;
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Xato holatini darvoza qatori ko'rsatadi.
    }
  }

  /// [ruleId] ni qabul qiladi (`POST /marketplace/service-rules/{id}/accept
  /// {device}`). Natija: qabul qilindi (true) yoki xato (holatdagi `errors`
  /// ga yoziladi). Qabul paytida qayta bosish — e'tiborsiz.
  Future<bool> accept(String ruleId) async {
    final current = state.value;
    if (current == null || current.accepting.contains(ruleId)) return false;
    state = AsyncData(
      current.copyWith(accepting: {...current.accepting, ruleId}, errors: Map.of(current.errors)..remove(ruleId)),
    );
    try {
      final res = await ref.read(sellerServicesRepositoryProvider).acceptRule(ruleId);
      if (!res.accepted) throw StateError('rule_not_accepted');
      if (!ref.mounted) return true;
      final now = state.value ?? current;
      final at = res.acceptedAt ?? DateTime.now().toUtc();
      final rules = [for (final r in now.rules) r.id == ruleId ? r.acceptedCopy(at) : r];
      state = AsyncData(
        now.copyWith(
          rules: rules,
          allAccepted: res.allAccepted == true || rules.every((r) => r.accepted),
          accepting: {...now.accepting}..remove(ruleId),
          acceptedAny: true,
        ),
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      final now = state.value ?? current;
      state = AsyncData(
        now.copyWith(accepting: {...now.accepting}..remove(ruleId), errors: {...now.errors, ruleId: e}),
      );
      return false;
    }
  }
}
