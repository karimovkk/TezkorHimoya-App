import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Holat belgilarining umumiy "yurak urishi": ekrandagi hamma `IconBadge`
/// navbatdagi harakatini shu bitta taymer bilan, bir vaqtda boshlaydi.
///
/// Nega umumiy: belgilar bir vaqtda harakatlanib, bir vaqtda dam oladi —
/// dam paytida birorta ham kadr so'ralmaydi (batareya tejaladi, telefon har
/// [period] da bir marta uyg'onadi) va testlardagi `pumpAndSettle` doim
/// tinch oraliq topadi (har belgining o'z taymeri bo'lsa, ekran va oynadagi
/// belgilar navbat bilan kadr so'rab, cheksiz davom etishi mumkin edi).
///
/// Bosqich (fazasi) birinchi a'zo qo'shilganda boshlanadi va keyingi
/// a'zolar qo'shilganda **qaytadan boshlanmaydi** — aks holda tez-tez
/// qo'shilayotgan belgilar (ro'yxat surilishi, tablar almashishi) eski
/// belgilarning navbatini cheksiz kechiktirardi. Yangi a'zo o'z birinchi
/// harakatini darhol qiladi, keyin umumiy urishga qo'shiladi; harakati
/// tugaganiga 1 s bo'lmagan a'zo shu urishni o'tkazib yuboradi (`IconBadge`).
///
/// Har harakatning faol qismi ≤ 2,6 s (`StateMotion.longest`), [period] —
/// 3,6 s: urishdan urishgacha kamida 1 s dam. Taymer faqat a'zo bor va ilova
/// old fonda bo'lganda ishlaydi.
class StateBeat with WidgetsBindingObserver {
  StateBeat._();

  /// Ilovadagi yagona nusxa.
  static final StateBeat instance = StateBeat._();

  /// Ikki "urish" orasidagi vaqt.
  static const period = Duration(milliseconds: 3600);

  final _members = <VoidCallback>{};
  Timer? _timer;
  bool _observing = false;
  bool _foreground = true;

  /// Taymer ishlayaptimi (testlar uchun).
  @visibleForTesting
  bool get ticking => _timer != null;

  /// A'zolar soni (testlar uchun).
  @visibleForTesting
  int get members => _members.length;

  /// [onBeat] har [period] da chaqiriladi. Taymer ishlamayotgan bo'lsa —
  /// shu paytdan boshlanadi; ishlayotgan bo'lsa bosqichi o'zgarmaydi.
  void join(VoidCallback onBeat) {
    if (!_members.add(onBeat)) return;
    if (!_observing) {
      _observing = true;
      final binding = WidgetsBinding.instance..addObserver(this);
      // Kuzatilmagan paytda holat o'zgargan bo'lishi mumkin — joriysini o'qiymiz.
      _foreground = _isForeground(binding.lifecycleState);
    }
    _ensureTimer();
  }

  /// [onBeat] endi chaqirilmaydi; a'zo qolmasa taymer to'xtaydi.
  void leave(VoidCallback onBeat) {
    if (!_members.remove(onBeat) || _members.isNotEmpty) return;
    _stopTimer();
    if (_observing) {
      _observing = false;
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  void _ensureTimer() {
    if (_timer != null || _members.isEmpty || !_foreground) return;
    _timer = Timer.periodic(period, (_) => _beat());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _beat() {
    for (final onBeat in List.of(_members)) {
      if (_members.contains(onBeat)) onBeat();
    }
  }

  /// Kadrlar chiziladigan holat (noma'lum — ilova endi ochilgan).
  static bool _isForeground(AppLifecycleState? state) =>
      state == null || state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = _isForeground(state);
    if (foreground == _foreground) return;
    _foreground = foreground;
    // Fonda — taymer to'xtaydi; qaytganda yangi bosqich bilan boshlanadi.
    if (foreground) {
      _ensureTimer();
    } else {
      _stopTimer();
    }
  }
}
