import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_repository.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_rules.dart';

/// Joriy huquqiy hujjatlar (faol, har slug uchun eng yangi versiya) ilova
/// tilida. Sozlamalardagi ro'yxat va ro'yxatdan o'tishdagi rozilik bandlari
/// shundan olinadi. Til almashsa qayta yuklanadi.
final currentLegalDocsProvider =
    AsyncNotifierProvider.autoDispose<CurrentLegalDocsController, List<ConsentDoc>>(CurrentLegalDocsController.new);

class CurrentLegalDocsController extends AsyncNotifier<List<ConsentDoc>> {
  @override
  Future<List<ConsentDoc>> build() async {
    final lang = ref.watch(langCodeProvider);
    final docs = await ref.read(legalRepositoryProvider).listDocs(lang);
    return ConsentRules.currentConsents(docs);
  }
}
