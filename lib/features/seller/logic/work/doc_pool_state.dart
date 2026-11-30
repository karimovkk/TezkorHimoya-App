import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';

/// Navbatdagi ishni olish natijasi.
enum DocClaimOutcome {
  claimed,

  /// Boshqa advokat oldi (409).
  taken,

  /// Bu hisob ola olmaydi (403) — tugma yashiriladi.
  denied,
}

/// Navbatchi navbat va olingan/yo'qolgan kartochkalar.
class DocPoolState {
  const DocPoolState({required this.items, this.outcomes = const {}});

  final List<DocPoolItem> items;
  final Map<String, DocClaimOutcome> outcomes;

  /// Olingan va boshqasi olganlari darhol yashiriladi.
  List<DocPoolItem> get visible => items.where((p) {
        final o = outcomes[p.id];
        return o != DocClaimOutcome.claimed && o != DocClaimOutcome.taken;
      }).toList();

  DocPoolState copyWith({List<DocPoolItem>? items, Map<String, DocClaimOutcome>? outcomes}) =>
      DocPoolState(items: items ?? this.items, outcomes: outcomes ?? this.outcomes);
}
