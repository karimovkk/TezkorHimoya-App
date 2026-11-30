/// Yuklash uchun qurilmadan tanlangan fayl. Mazmuni diskda ([path]) yoki
/// xotirada ([bytes]).
class WorkUpload {
  const WorkUpload({required this.name, required this.size, this.path, this.bytes});

  final String name;

  /// Baytlar soni.
  final int size;
  final String? path;
  final List<int>? bytes;

  /// Kengaytma, kichik harflarda, nuqtasiz (`docx`).
  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 || i == name.length - 1 ? '' : name.substring(i + 1).toLowerCase();
  }
}
