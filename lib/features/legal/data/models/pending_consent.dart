/// Qurilmada qabul qilingan, lekin serverda hali yo'q rozilik:
/// `Prefs.pendingConsents` dagi `"<id>|<version>"` yozuvi.
///
/// Server butunlay rad etgani `"<id>|<version>|refused"`: u qayta
/// yuborilmaydi, lekin qabul qilingani qurilmada qoladi va foydalanuvchidan
/// qayta so'ralmaydi (web `refused: true`).
///
/// Token ham, shaxsiy ma'lumot ham saqlanmaydi — faqat hujjat ID va versiyasi.
class PendingConsent {
  const PendingConsent(this.id, this.version, {this.refused = false});

  final String id;
  final String version;

  /// Server rad etgan (400/403/404/422): hech qachon qayta yuborilmaydi.
  final bool refused;

  static const _refusedMark = '|refused';

  /// `"<id>|<version>"` (oxirida `|refused` bo'lishi mumkin) → yozuv.
  /// ID bo'sh bo'lsa — null.
  static PendingConsent? parse(String raw) {
    final refused = raw.endsWith(_refusedMark);
    final body = refused ? raw.substring(0, raw.length - _refusedMark.length) : raw;
    final i = body.indexOf('|');
    final id = (i < 0 ? body : body.substring(0, i)).trim();
    final version = i < 0 ? '' : body.substring(i + 1).trim();
    return id.isEmpty ? null : PendingConsent(id, version, refused: refused);
  }

  String encode() => refused ? '$id|$version$_refusedMark' : '$id|$version';

  /// Server rad etgan nusxasi.
  PendingConsent asRefused() => PendingConsent(id, version, refused: true);

  @override
  bool operator ==(Object other) =>
      other is PendingConsent && other.id == id && other.version == version && other.refused == refused;

  @override
  int get hashCode => Object.hash(id, version, refused);

  @override
  String toString() => 'PendingConsent($id, $version${refused ? ', refused' : ''})';
}
