import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/labelled.dart';

/// Forma varianti: `{value, label, label_i18n}`.
class ConfigOption {
  const ConfigOption({required this.value, required this.label});

  final String value;
  final Labelled label;

  factory ConfigOption.fromJson(Map<String, dynamic> j) =>
      ConfigOption(value: str(j['value']).trim(), label: Labelled.fromJson(j));

  static List<ConfigOption> listOfJson(Object? raw) =>
      mapList(raw, ConfigOption.fromJson).where((o) => o.value.isNotEmpty).toList();
}
