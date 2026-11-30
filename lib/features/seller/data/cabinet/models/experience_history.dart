import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_review.dart';

/// `GET /marketplace/me/experience/{id}/history` — versiyalar va qarorlar.
class ExperienceHistory {
  const ExperienceHistory({required this.items, required this.reviews});

  /// Versiya bo'yicha o'sish tartibida.
  final List<ExperienceItem> items;
  final List<ExperienceReview> reviews;

  factory ExperienceHistory.fromJson(Map<String, dynamic> j) {
    final items = listOf(j['items']).map(ExperienceItem.fromJson).whereType<ExperienceItem>().toList()
      ..sort((a, b) {
        final v = (a.version ?? 0).compareTo(b.version ?? 0);
        return v != 0 ? v : a.submittedAt.compareTo(b.submittedAt);
      });
    return ExperienceHistory(items: items, reviews: mapList(j['reviews'], ExperienceReview.fromJson));
  }
}
