import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';

/// Qo'ng'iroq holati oqimi — `GET /secure-chats/{room}/calls/{call}` natijasi
/// ([CallInfo]: ishtirokchilar, ruxsatlar, vaqt chegaralari, pauza, yozib
/// olish). 3-faza modullari (ishtirokchilar, qolgan vaqt, pauza, uzaytirish,
/// yozib olish) shuni `ref.watch` qiladi — o'zi alohida so'rov yubormaydi.
///
/// Manba — qo'ng'iroq boshqaruvchisi (`CallController`): u holatni ulanishda,
/// har 15 s (pauzada 3 s) va har `call.*` hodisasida o'qiydi va shu yerga
/// e'lon qiladi ([publish]). null — hali o'qilmagan (yoki qo'ng'iroq yo'li
/// yo'q: 403/404).
///
/// - [refresh] — darhol qayta o'qish (modul amali bajarilgach);
/// - [apply] — amal javobidagi yangi holat (masalan `POST .../pause` javobi
///   CallSessionOut): boshqaruvchi uni qo'llaydi (pauza, tugash) va e'lon qiladi.
///
/// Argument — o'sha [CallSession] obyekti (faol qo'ng'iroqniki).
final callMetaProvider = NotifierProvider.autoDispose.family<CallMetaController, CallInfo?, CallSession>(
  CallMetaController.new,
);

class CallMetaController extends Notifier<CallInfo?> {
  CallMetaController(this.session);

  final CallSession session;

  Future<void> Function()? _reload;
  void Function(CallInfo info)? _apply;

  @override
  CallInfo? build() {
    ref.onDispose(() {
      _reload = null;
      _apply = null;
    });
    return null;
  }

  /// Boshqaruvchi ulanadi: qayta o'qish va tashqi holatni qo'llash usullari.
  void bind({required Future<void> Function() reload, required void Function(CallInfo info) apply}) {
    _reload = reload;
    _apply = apply;
  }

  /// Boshqaruvchi yopildi.
  void unbind() {
    _reload = null;
    _apply = null;
  }

  /// Boshqaruvchi ulanganmi (qo'ng'iroq davom etmoqda).
  bool get bound => _reload != null;

  /// Boshqaruvchi o'qigan yangi holat.
  void publish(CallInfo info) {
    if (ref.mounted) state = info;
  }

  /// Darhol qayta o'qish. Boshqaruvchi bo'lmasa — hech narsa.
  Future<void> refresh() async {
    final reload = _reload;
    if (reload != null) await reload();
  }

  /// Amal javobidagi holat: boshqaruvchi bo'lsa — u qo'llaydi va e'lon qiladi,
  /// bo'lmasa — faqat e'lon qilinadi.
  void apply(CallInfo info) {
    final apply = _apply;
    if (apply != null) {
      apply(info);
    } else {
      publish(info);
    }
  }
}
