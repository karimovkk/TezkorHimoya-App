import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';

/// Taklifga javob natijasi.
enum OfferOutcome {
  accepted,
  declined,

  /// Boshqa ijrochi oldi (409) — kartochka ro'yxatdan olinadi.
  taken,

  /// Javob muddati tugadi (`assignment_response_deadline_expired`).
  expired,
}

/// Umumiy javob natijasi ([AnswerOutcome]) takliflar ro'yxatidagi ko'rinishda;
/// 403 ([AnswerOutcome.forbidden]) — null (sababi alohida saqlanadi).
OfferOutcome? offerOutcomeOf(AnswerOutcome o) => switch (o) {
  AnswerOutcome.accepted => OfferOutcome.accepted,
  AnswerOutcome.declined => OfferOutcome.declined,
  AnswerOutcome.taken => OfferOutcome.taken,
  AnswerOutcome.expired => OfferOutcome.expired,
  AnswerOutcome.forbidden => null,
};

/// Takliflar ro'yxati va har birining javob holati.
class OffersState {
  const OffersState({required this.items, this.outcomes = const {}, this.forbidden = const {}});

  final List<OpenOffer> items;

  /// Javob berilgan takliflar (badge ko'rsatiladi).
  final Map<String, OfferOutcome> outcomes;

  /// 403: bu hisob javob bera olmaydi — server javobi (matni UI da
  /// tarjima qilinadi: server matnlari faqat o'zbekcha keladi).
  final Map<String, ApiError> forbidden;

  /// Ko'rinadigan takliflar (boshqasi olganlari yashiriladi).
  List<OpenOffer> get visible => items.where((o) => outcomes[o.id] != OfferOutcome.taken).toList();

  OffersState copyWith({
    List<OpenOffer>? items,
    Map<String, OfferOutcome>? outcomes,
    Map<String, ApiError>? forbidden,
  }) => OffersState(
    items: items ?? this.items,
    outcomes: outcomes ?? this.outcomes,
    forbidden: forbidden ?? this.forbidden,
  );
}
