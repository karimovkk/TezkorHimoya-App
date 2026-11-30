import 'package:flutter/foundation.dart' show immutable;

/// Fayl qayerdan olindi.
enum DocPickSource { scan, gallery, files }

/// Mijoz tanlagan (yoki skanerlagan) fayl — hali yuborilmagan.
@immutable
class PickedDocFile {
  const PickedDocFile({required this.path, required this.name, required this.size, required this.source, this.pages});

  /// Telefondagi fayl yo'li (vaqtinchalik papkada).
  final String path;

  /// Advokat ko'radigan nom (kengaytmasi bilan): skan — `<hujjat nomi>.pdf`,
  /// rasm — `<hujjat nomi>.jpg`, fayl — asl nomi (xavfsiz belgilar bilan).
  final String name;

  /// Bayt.
  final int size;
  final DocPickSource source;

  /// Skandagi varaqlar soni (bilinsa).
  final int? pages;

  /// Kengaytma, kichik harflarda, nuqtasiz ('' — yo'q).
  String get ext {
    final n = name.toLowerCase();
    final dot = n.lastIndexOf('.');
    return dot < 0 || dot == n.length - 1 ? '' : n.substring(dot + 1);
  }

  bool get isImage => const {'jpg', 'jpeg', 'png', 'webp'}.contains(ext);
  bool get isPdf => ext == 'pdf';

  /// Fayl turi yozuvi: "PDF", "DOCX", "JPG".
  String get kindLabel => ext.isEmpty ? '' : ext.toUpperCase();
}
