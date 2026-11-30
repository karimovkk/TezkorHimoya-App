import 'package:tezkor_himoya_app/features/seller_clients/data/models/seller_client.dart';

/// Ro'yxat guruhi (kapsula filtr): Hammasi · Faol · So'nggi · Ziddiyatli.
///
/// Web: `desk/apps/ClientsApp.tsx` (`all`, `active`, `recent`, `conflict`).
enum ClientGroup { all, active, recent, conflict }

/// Guruhlash, qidiruv va tartib (sof funksiyalar — testlanadi).
abstract final class ClientGroups {
  /// Mijoz [group] ga kiradimi: faol — faol ishi bor; so'nggi — faolligi
  /// ma'lum; ziddiyatli — to'qnashuv ehtimoli bor.
  static bool contains(ClientGroup group, SellerClient c) => switch (group) {
    ClientGroup.all => true,
    ClientGroup.active => c.active,
    ClientGroup.recent => c.lastActiveAt != null,
    ClientGroup.conflict => c.hasConflict,
  };

  static int count(List<SellerClient> all, ClientGroup group) => all.where((c) => contains(group, c)).length;

  /// Apostrof va bo'shliqlar bir xil ko'rinishga (o'zbek lotinidagi ʻ, ʼ, ’, `).
  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp('[ʻʼ‘’`´]'), "'").replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  /// Qidiruv: ism bo'yicha (katta-kichik harf va apostrof farqisiz); so'rovda
  /// kamida 4 ta raqam bo'lsa — backend ochgan telefon raqami bo'yicha ham.
  static bool matches(SellerClient c, String query) {
    final q = _norm(query);
    if (q.isEmpty) return true;
    if (_norm(c.name).contains(q)) return true;
    final digits = _digits(query);
    return digits.length >= 4 && c.phone.isNotEmpty && _digits(c.phone).contains(digits);
  }

  /// Ko'rsatiladigan ro'yxat: guruh va qidiruv bo'yicha; tartib (2026-11-26, egasi: "oxirgi ish yoki mijoz
  /// birinchi") — hamma guruhda eng yangi faollik birinchi, faolligi noma'lumlar oxirida ism bo'yicha.
  static List<SellerClient> shown(List<SellerClient> all, ClientGroup group, String query) {
    final out = [
      for (final c in all)
        if (contains(group, c) && matches(c, query)) c,
    ];
    out.sort(_byRecent);
    return out;
  }

  static int _byRecent(SellerClient a, SellerClient b) {
    // Faolligi yo'q (yangi qo'shilgan) mijoz — qo'shilgan vaqti bo'yicha.
    final x = a.lastActiveAt ?? a.createdAt, y = b.lastActiveAt ?? b.createdAt;
    if (x != null && y != null) {
      final c = y.compareTo(x);
      if (c != 0) return c;
    } else if (x != null || y != null) {
      return x != null ? -1 : 1;
    }
    return _byName(a, b);
  }

  static int _byName(SellerClient a, SellerClient b) {
    final x = _norm(a.name);
    final y = _norm(b.name);
    if (x.isEmpty != y.isEmpty) return x.isEmpty ? 1 : -1;
    final c = x.compareTo(y);
    return c != 0 ? c : a.id.compareTo(b.id);
  }
}
