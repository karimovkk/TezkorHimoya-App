/// Qurilmadan tanlangan (suratga olingan, skanerlangan yoki yozilgan),
/// yuborishga tayyor fayl.
class PickedChatFile {
  const PickedChatFile({
    required this.path,
    required this.name,
    required this.size,
    this.messageType = 'file',
    this.duration,
    this.levels = const [],
    this.temp = false,
  });

  /// Qurilmadagi to'liq yo'l.
  final String path;

  /// Yuboriladigan nom (kengaytmasi bilan — server turini shunga qarab biladi).
  final String name;

  /// Baytlarda (0 — noma'lum).
  final int size;

  /// `file` yoki `voice` (`message_type`).
  final String messageType;

  /// Ovozli xabar davomiyligi (pufakchada ko'rsatish uchun).
  final Duration? duration;

  /// Ovozli xabar to'lqini (0..1).
  final List<double> levels;

  /// Ilovaning vaqtinchalik nusxasi (kamera, skaner, ovozli xabar):
  /// yuborilgach yoki tashlanganda o'chiriladi.
  final bool temp;

  bool get isVoice => messageType == 'voice';
}
