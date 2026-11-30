import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kirish animatsiyasi (logo yig'ilishi) tugadimi. Ilova ochilganda `false`:
/// router splash'da kutadi, animatsiya tugagach `done()` chaqiriladi va
/// foydalanuvchi kerakli sahifaga o'tadi. Ilova fondan qaytganda qayta
/// o'ynalmaydi (holat jarayon davomida saqlanadi).
final introDoneProvider = NotifierProvider<IntroDoneController, bool>(IntroDoneController.new);

class IntroDoneController extends Notifier<bool> {
  @override
  bool build() => false;

  void done() {
    if (!state) state = true;
  }
}
