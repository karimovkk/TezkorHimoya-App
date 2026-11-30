import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';

/// Oxirgi tekshiruvda topilgan, qabul qilinmagan hujjatlar (darvoza ekrani uchun).
class ConsentGateDocs {
  const ConsentGateDocs({this.docs = const [], this.updated = false});

  final List<ConsentDoc> docs;

  /// Avval eski versiyasi qabul qilingan — "hujjatlar yangilandi" sarlavhasi.
  final bool updated;
}

/// Darvoza ekrani shu ro'yxatni ko'rsatadi. Faqat `ConsentGateController` yozadi.
final consentGateDocsProvider =
    NotifierProvider<ConsentGateDocsController, ConsentGateDocs>(ConsentGateDocsController.new);

class ConsentGateDocsController extends Notifier<ConsentGateDocs> {
  @override
  ConsentGateDocs build() => const ConsentGateDocs();

  void set(ConsentGateDocs value) => state = value;

  void clear() => state = const ConsentGateDocs();
}
