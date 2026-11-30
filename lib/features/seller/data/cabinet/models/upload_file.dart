/// Yuklash uchun tanlangan fayl (qurilmadan). Mazmuni xotirada yoki diskda.
class UploadFile {
  const UploadFile({required this.name, required this.size, this.path, this.bytes});

  final String name;

  /// Baytlar soni.
  final int size;

  /// Diskdagi yo'l (bo'lsa — fayl shu yerdan oqim bilan yuboriladi).
  final String? path;

  /// Yo'l bo'lmasa — fayl mazmuni.
  final List<int>? bytes;

  /// Kengaytma, kichik harflarda, nuqtasiz (`pdf`).
  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 || i == name.length - 1 ? '' : name.substring(i + 1).toLowerCase();
  }
}
