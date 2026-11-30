import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Ish joyidagi lavozim: `{title, started_at, ended_at, is_current, description}`.
class ExperiencePosition {
  const ExperiencePosition({
    required this.title,
    required this.startedAt,
    required this.endedAt,
    required this.isCurrent,
    required this.description,
  });

  final String title;

  /// ISO matn (server qanday bergan bo'lsa).
  final String startedAt;
  final String endedAt;
  final bool isCurrent;
  final String description;

  /// Nomsiz lavozim tashlanadi (null).
  static ExperiencePosition? fromJson(Map<String, dynamic> j) {
    final title = str(j['title']).trim();
    if (title.isEmpty) return null;
    final ended = str(j['ended_at']);
    return ExperiencePosition(
      title: title,
      startedAt: str(j['started_at']),
      endedAt: ended,
      isCurrent: j['is_current'] == true || (j['is_current'] == null && ended.isEmpty),
      description: str(j['description']),
    );
  }

  /// Yozuvning lavozimlari; eski yozuvda bitta tekis lavozim (`position`).
  static List<ExperiencePosition> listOfRecord(Map<String, dynamic> d) {
    final list = listOf(d['positions'])
        .whereType<Map>()
        .map((m) => ExperiencePosition.fromJson(dict(m)))
        .whereType<ExperiencePosition>()
        .toList();
    if (list.isNotEmpty) return list;
    final one = ExperiencePosition.fromJson({
      'title': d['position'],
      'started_at': d['started_at'],
      'ended_at': d['ended_at'],
      'is_current': d['is_current'],
    });
    return one == null ? const [] : [one];
  }
}
