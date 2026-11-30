import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir joydan boshqasiga yuboriladigan fayl (skan, boshqa ilovadan kelgan hujjat).
class OutboxFile {
  const OutboxFile({required this.path, required this.name, required this.size, this.temp = true});

  /// Telefondagi to'liq yo'l.
  final String path;

  /// Ko'rinadigan nom (kengaytmasi bilan).
  final String name;

  /// Bayt.
  final int size;

  /// Vaqtinchalik nusxa — ishlatilgach yoki bekor qilinganda o'chiriladi.
  final bool temp;

  String get ext {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  bool get isPdf => ext == 'pdf';
}

/// "Chiquvchi fayllar" qutisi (2026-11-26, egasi: "skaner qilingandan keyin saqlash bosilganda qayerga tushishini
/// tanlashi kerak"; "har qanaqa ilovadan hujjatlarni qabul qila olishi kerak"): fayl qutiga qo'yiladi va tanlangan
/// joy ochiladi — "Fayllarim" (pastda "Shu papkaga yuklash") yoki chatlar ("Chatni tanlang" → chatda yuborishga
/// tayyor). Qabul qiluvchi [take] bilan oladi; [clear] — bekor (vaqtinchalik nusxalar o'chiriladi). Bo'limlar bir-
/// birini import qilmaydi — hamma shu yadro holati orqali.
final shareOutboxProvider = NotifierProvider<ShareOutbox, List<OutboxFile>?>(ShareOutbox.new);

class ShareOutbox extends Notifier<List<OutboxFile>?> {
  @override
  List<OutboxFile>? build() => null;

  void put(List<OutboxFile> files) {
    final old = state;
    state = files.isEmpty ? null : List.unmodifiable(files);
    if (old != null) _discard(old.where((f) => !files.any((n) => n.path == f.path)));
  }

  /// Oladi va bo'shatadi (fayllarni endi oluvchi boshqaradi).
  List<OutboxFile>? take() {
    final files = state;
    state = null;
    return files;
  }

  /// Bekor: vaqtinchalik nusxalar o'chiriladi.
  void clear() {
    final files = state;
    state = null;
    if (files != null) _discard(files);
  }

  static void _discard(Iterable<OutboxFile> files) {
    for (final f in files) {
      if (!f.temp) continue;
      File(f.path).delete().then((_) {}, onError: (Object _) {});
    }
  }
}
