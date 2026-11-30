import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';
import 'package:tezkor_himoya_app/features/auth/logic/auth_feedback.dart';

/// Kod oynasi (`RegisterChannelSheet`) holati. Ro'yxatdan o'tish sahifasiga
/// tegishli (u yaratadi va yo'q qiladi): so'rovni sahifa yuboradi va natijani
/// shu yerga yozadi — oyna surib yopilgan bo'lsa ham natija yo'qolmaydi.
class RegisterChannelSheetModel extends ChangeNotifier {
  OtpChannel _selected = OtpChannel.preferred;
  AuthFeedback? _feedback;
  bool _onCodeStep = false;
  int _closeToken = 0;

  /// Tanlangan kanal.
  OtpChannel get selected => _selected;

  /// Oynadagi xabar (xato yoki ma'lumot); null — yo'q.
  AuthFeedback? get feedback => _feedback;

  /// Oyna kod qadamidan ochilgan ("Kodni boshqa usulda olish").
  bool get onCodeStep => _onCodeStep;

  /// Har [close] da oshadi: ochiq oyna shuni ko'rib o'zini yopadi.
  int get closeToken => _closeToken;

  /// Kanal tanlanadi, eski xabar olib tashlanadi.
  void select(OtpChannel c) {
    if (_selected == c && _feedback == null) return;
    _selected = c;
    _feedback = null;
    notifyListeners();
  }

  set feedback(AuthFeedback? f) {
    if (identical(_feedback, f)) return;
    _feedback = f;
    notifyListeners();
  }

  set onCodeStep(bool v) {
    if (_onCodeStep == v) return;
    _onCodeStep = v;
    notifyListeners();
  }

  /// Ochiq oyna yopilsin (so'rov natijasi formada yoki kod qadamida
  /// ko'rsatiladi).
  void close() {
    _closeToken++;
    notifyListeners();
  }
}
