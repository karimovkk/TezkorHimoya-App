import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/config_option.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/evidence_rules.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/labelled.dart';

/// `GET /marketplace/me/achievements/config` — yutuq formasining yagona
/// manbai (web `achievementConfigOf`).
class AchievementConfig {
  const AchievementConfig({
    required this.stages,
    required this.results,
    required this.evidence,
    required this.descMin,
    required this.descMax,
    required this.warning,
    required this.workflow,
  });

  final List<ConfigOption> stages;
  final List<ConfigOption> results;
  final EvidenceRules evidence;
  final int descMin;

  /// 0 — cheklanmagan.
  final int descMax;
  final Labelled warning;
  final List<String> workflow;

  factory AchievementConfig.fromJson(Map<String, dynamic> j) {
    final desc = dict(j['description']);
    return AchievementConfig(
      stages: ConfigOption.listOfJson(j['process_stages']),
      results: ConfigOption.listOfJson(j['result_scopes']),
      evidence: EvidenceRules.fromJson(j['evidence']),
      descMin: intOf(desc['min_length']),
      descMax: intOf(desc['max_length']),
      warning: Labelled.of(j['warning'], j['warning_i18n']),
      workflow: strList(j['workflow']),
    );
  }

  /// Bosqich yoki natija nomi: yozuvning o'z yorlig'i, bo'lmasa config varianti.
  String labelOf(String value, List<ConfigOption> options, Labelled? own, String lang) =>
      labelWith(value, options, own, (x) => x.textFor(lang));

  /// [labelOf] — yorliq matnini [text] tanlaydi (ekranda: ilova tili va
  /// yozuvi, `serverI18n`).
  String labelWith(String value, List<ConfigOption> options, Labelled? own, String Function(Labelled label) text) {
    if (value.isEmpty) return '';
    final mine = own == null ? '' : text(own);
    if (mine.isNotEmpty) return mine;
    for (final o in options) {
      if (o.value == value) return text(o.label);
    }
    return '';
  }
}
