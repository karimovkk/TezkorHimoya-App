import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';

/// Bitta hujjat to'liq matni bilan: `GET /legal/consents/by-slug/{slug}?lang=`
/// (kanonik slug yoki taxallus). Til almashsa qayta yuklanadi.
final legalDocumentProvider =
    AsyncNotifierProvider.autoDispose.family<LegalDocumentController, ConsentDoc, String>(LegalDocumentController.new);

class LegalDocumentController extends AsyncNotifier<ConsentDoc> {
  LegalDocumentController(this.slug);

  final String slug;

  @override
  Future<ConsentDoc> build() async {
    final lang = ref.watch(langCodeProvider);
    return ref.read(legalRepositoryProvider).getDocBySlug(slug, lang);
  }
}
