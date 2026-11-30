import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Bitta kartada ko'rsatiladigan xizmatlar guruhi (`groups[]`).
///
/// Masalan backend `second_opinion` = yakka + guruh ikkinchi fikr.
class UrgentGroup {
  const UrgentGroup({required this.key, required this.title, required this.items});

  final String key;

  /// Backend nomi (faqat o'zbekcha; ilova o'z tarjimasini afzal ko'radi).
  final String title;

  /// Guruhdagi `service_kind` lar.
  final List<String> items;

  bool get isValid => key.isNotEmpty && items.isNotEmpty;

  factory UrgentGroup.fromJson(Map<String, dynamic> j) => UrgentGroup(
        key: str(j['key']).trim(),
        title: str(j['title']).trim(),
        items: strList(j['items']),
      );
}
