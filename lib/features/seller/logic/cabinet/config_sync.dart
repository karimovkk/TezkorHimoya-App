/// Xizmat saqlangandan keyin uning marketplace sozlamasi
/// (`/marketplace/me/services/{id}/configuration`) bilan moslash natijasi.
enum ConfigSyncStatus {
  /// Moslandi (yoki backendda bu sozlama yo'q).
  ok,

  /// Ijrochi qoidalari qabul qilinmagan: xizmat marketplace'da yoqilmadi.
  rulesRequired,

  /// Sozlamani yozib bo'lmadi (xizmatning o'zi saqlangan).
  failed,
}

/// [ConfigSyncStatus] va (muvaffaqiyatsiz bo'lsa) server xatosi.
class ConfigSync {
  const ConfigSync(this.status, [this.error]);

  static const ok = ConfigSync(ConfigSyncStatus.ok);
  static const rulesRequired = ConfigSync(ConfigSyncStatus.rulesRequired);

  final ConfigSyncStatus status;

  /// [ConfigSyncStatus.failed] bo'lganda — sozlama so'rovining xatosi.
  final Object? error;
}
