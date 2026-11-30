import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/regions/region_label.dart';

import '../data/models/json_helpers.dart';

export '../data/models/json_helpers.dart' show notificationStatusOf;

/// Hodisa shabloni o'zgaruvchilari (web `templateVars`, lib/notifications.ts).
///
/// Backend sarlavha va matnni faqat o'zbekcha yozadi. Ma'lum hodisalar uchun
/// ilova o'z tarjima qilingan shablonini ko'rsatadi; shablon o'zgaruvchilari
/// `data` va server matnidan olinadi. Hammasi matn: `status` ekranda tarjima
/// qilinadi.
class NotificationTemplateVars {
  const NotificationTemplateVars({
    required this.body,
    required this.title,
    required this.order,
    required this.status,
    required this.doc,
    required this.caller,
    required this.service,
    required this.category,
    required this.region,
    required this.reason,
    required this.eventTitle,
    required this.sos,
  });

  /// Server matni (shablon uni iqtibos qilishi mumkin).
  final String body;
  final String title;

  /// Ishning ommaviy raqami (`order_work_id`, `work_id`); UUID bo'lagi emas.
  final String order;
  final String status;
  final String doc;
  final String caller;
  final String service;
  final String category;
  final String region;
  final String reason;
  final String eventTitle;

  /// SOS so'rovi: "toifa, hudud".
  final String sos;

  /// Backend matnidan olingan o'zgaruvchilar [f] bilan (ilova yozuviga
  /// o'girish — `serverText`). Ism (`caller_name`), ish raqami va holat kodi
  /// o'zgarmaydi; [userBody] — matn odam yozgan xabar (chat), u ham.
  NotificationTemplateVars serverTexts(String Function(String text) f, {bool userBody = false}) {
    String g(String s) => userBody ? s : f(s);
    return NotificationTemplateVars(
      body: g(body),
      title: f(title),
      order: order,
      status: status,
      doc: g(doc),
      // Qo'ng'iroq qilgan odamning ismi (`caller_name` yoki matn) — o'girilmaydi.
      caller: caller,
      service: g(service),
      category: g(category),
      region: f(region),
      reason: g(reason),
      eventTitle: g(eventTitle),
      sos: g(sos),
    );
  }

  /// [l] — ilova tili: `region` kaliti (`tashkent` — MOBILE §4, javoblarda
  /// endi kalit keladi) viloyat nomiga aylanadi ([regionLabelOf]; xom kalit
  /// ko'rsatilmaydi). null — qiymat o'zicha (eski chaqiruvlar).
  factory NotificationTemplateVars.of(Map<String, dynamic> data, String title, String body, {AppLocalizations? l}) {
    String text(String key) => str(data[key]).trim();
    final category = text('category');
    final region = l == null ? text('region') : regionLabelOf(l, text('region'));
    return NotificationTemplateVars(
      body: body,
      title: title,
      order: publicWorkId(data, const ['order_work_id', 'work_id']),
      status: notificationStatusOf(text('status')),
      doc: body,
      caller: text('caller_name').isNotEmpty ? text('caller_name') : body,
      service: body,
      category: category.isNotEmpty ? category : body,
      region: region,
      reason: body,
      eventTitle: text('title').isNotEmpty ? text('title') : body,
      sos: [category.isNotEmpty ? category : body, region].where((s) => s.isNotEmpty).join(', '),
    );
  }
}

/// Bildirishnoma chiqara oladigan ommaviy ish raqami (`ORD-XXXXX`). Bo'lmasa
/// '' — UUID ning bir qismi hech qachon ko'rsatilmaydi.
String publicWorkId(Map<String, dynamic> data, List<String> keys) {
  for (final k in keys) {
    final s = str(data[k]).trim();
    if (s.isNotEmpty) return s;
  }
  return '';
}

/// Bo'sh qolgan o'zgaruvchi qoldirgan izlarni yopadi: `()`, `«»`, ikki
/// bo'shliq, tinish belgisi oldidagi bo'shliq (web `tidy`).
String tidyTemplate(String s) => s
    .replaceAll(RegExp(r'\(\s*\)'), '')
    .replaceAll(RegExp(r'«\s*»'), '')
    .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
    .replaceAllMapped(RegExp(r'\s+([.,:;!?])'), (m) => m.group(1)!)
    .trim();

/// Noma'lum backend so'zi: `seller_selection` → `Seller selection` (web `humanizeSlug`).
String humanizeSlug(String s) {
  final cleaned = s
      .replaceFirst(RegExp(r'^(fixture|service|area|category)[-_]', caseSensitive: false), '')
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .trim();
  return cleaned.isEmpty ? s : cleaned[0].toUpperCase() + cleaned.substring(1);
}
