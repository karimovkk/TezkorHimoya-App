import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_rule.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Bitta xizmatning qoidalari va ularni qabul qilish (web `rulesGate.ts`):
/// `GET /marketplace/service-rules?service_id=` va
/// `POST /marketplace/service-rules/{id}/accept {device}`.
///
/// Tartib oyna ochilganda bir marta belgilanadi (qabul qilingan qoida o'z
/// joyida qoladi — ro'yxat sakramaydi): avval [ServiceRulesController.focusIds]
/// dagi (xizmatni yoqishga to'sqinlik qilgan) qabul qilinmaganlar, keyin
/// qolgan qabul qilinmaganlar (kuchga kirish vaqti bo'yicha), oxirida qabul
/// qilinganlar — web `orderRules` kabi.
final serviceRulesProvider = AsyncNotifierProvider.autoDispose
    .family<ServiceRulesController, ServiceRulesState, ServiceRulesArgs>(ServiceRulesController.new);

/// [serviceRulesProvider] argumenti: xizmat va (xatodan kelgan) to'sqinlik
/// qilayotgan qoidalar.
class ServiceRulesArgs {
  const ServiceRulesArgs(this.serviceId, {this.focusIds = const []});

  final String serviceId;
  final List<String> focusIds;

  @override
  bool operator ==(Object other) =>
      other is ServiceRulesArgs && other.serviceId == serviceId && _sameList(other.focusIds, focusIds);

  @override
  int get hashCode => Object.hash(serviceId, Object.hashAll(focusIds));

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Qoidalar oynasining holati.
class ServiceRulesState {
  const ServiceRulesState({
    required this.rules,
    required this.allAccepted,
    this.focus = const {},
    this.accepting = const {},
    this.errors = const {},
    this.acceptedAny = false,
  });

  /// Ko'rsatish tartibida.
  final List<ServiceRule> rules;

  /// Server aytgan (yoki qabullardan keyin hisoblangan) "hammasi qabul qilingan".
  final bool allAccepted;

  /// Xizmatni yoqishga to'sqinlik qilayotgan qoidalar id lari.
  final Set<String> focus;

  /// Hozir qabul qilinayotgan qoidalar.
  final Set<String> accepting;

  /// Qabul qilib bo'lmagan qoidalar → xato.
  final Map<String, Object> errors;

  /// Shu oynada kamida bitta qoida qabul qilindi (xizmatlar ro'yxati qayta
  /// o'qilishi kerak — backend avval faol bo'lgan xizmatlarni o'zi tiklaydi).
  final bool acceptedAny;

  int get missingCount => rules.where((r) => !r.accepted).length;

  /// Qabul qilinadigan qoida qolmadi.
  bool get done => missingCount == 0;

  ServiceRulesState copyWith({
    List<ServiceRule>? rules,
    bool? allAccepted,
    Set<String>? accepting,
    Map<String, Object>? errors,
    bool? acceptedAny,
  }) => ServiceRulesState(
    rules: rules ?? this.rules,
    allAccepted: allAccepted ?? this.allAccepted,
    focus: focus,
    accepting: accepting ?? this.accepting,
    errors: errors ?? this.errors,
    acceptedAny: acceptedAny ?? this.acceptedAny,
  );
}

class ServiceRulesController extends AsyncNotifier<ServiceRulesState> {
  ServiceRulesController(this.args);

  final ServiceRulesArgs args;

  @override
  Future<ServiceRulesState> build() async {
    final result = await ref.read(sellerServicesRepositoryProvider).serviceRules(args.serviceId);
    return ServiceRulesState(
      rules: orderRules(result.items, args.focusIds),
      allAccepted: result.allAccepted,
      focus: {...args.focusIds},
    );
  }

  /// Web `orderRules`: to'sqinlik qilayotganlar ([focusIds] tartibida), qolgan
  /// qabul qilinmaganlar, keyin qabul qilinganlar. Ichida — kuchga kirish
  /// vaqti, keyin nom bo'yicha (web `byEffective`).
  static List<ServiceRule> orderRules(List<ServiceRule> rules, List<String> focusIds) {
    int time(ServiceRule r) => r.effectiveAt?.millisecondsSinceEpoch ?? 0;
    final sorted = [...rules]
      ..sort((a, b) {
        final t = time(a).compareTo(time(b));
        return t != 0 ? t : a.label.compareTo(b.label);
      });
    final focus = focusIds.toSet();
    final blocking = <ServiceRule>[
      for (final id in focusIds) ...sorted.where((r) => r.id == id && !r.accepted).take(1),
    ];
    return [
      ...blocking,
      ...sorted.where((r) => !r.accepted && !focus.contains(r.id)),
      ...sorted.where((r) => r.accepted),
    ];
  }

  /// [ruleId] ni qabul qiladi. Natija: qabul qilindi (true) yoki xato
  /// (holatdagi `errors` ga yoziladi). Qabul paytida qayta bosish — e'tiborsiz.
  Future<bool> accept(String ruleId) async {
    final current = state.value;
    if (current == null || current.accepting.contains(ruleId)) return false;
    state = AsyncData(
      current.copyWith(accepting: {...current.accepting, ruleId}, errors: Map.of(current.errors)..remove(ruleId)),
    );
    try {
      final res = await ref.read(sellerServicesRepositoryProvider).acceptRule(ruleId);
      if (!res.accepted) throw StateError('rule_not_accepted');
      // Oyna yopilgan bo'lsa ham qoida serverda qabul qilindi (ro'yxat qayta o'qilsin).
      if (!ref.mounted) return true;
      final now = state.value ?? current;
      final at = res.acceptedAt ?? DateTime.now().toUtc();
      final rules = [for (final r in now.rules) r.id == ruleId ? r.acceptedCopy(at) : r];
      final every = rules.every((r) => r.accepted);
      state = AsyncData(
        now.copyWith(
          rules: rules,
          // Web kabi: server "hammasi" desa yoki ro'yxatdagi hamma qoida qabul qilingan bo'lsa.
          allAccepted: res.allAccepted == true || every,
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
