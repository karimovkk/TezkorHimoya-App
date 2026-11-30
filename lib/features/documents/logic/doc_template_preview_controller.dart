import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_template_controller.dart';

/// Shablon namunasi matni: backend chizgani (`POST …/render`), xato yoki
/// bo'sh bo'lsa — shablonning o'z matni (`template_text`). '' — ko'rsatib
/// bo'lmadi.
final docTemplatePreviewProvider = AsyncNotifierProvider.autoDispose
    .family<DocTemplatePreviewController, String, String>(DocTemplatePreviewController.new);

class DocTemplatePreviewController extends AsyncNotifier<String> {
  DocTemplatePreviewController(this.templateId);

  final String templateId;

  @override
  Future<String> build() async {
    final tpl = await ref.watch(docTemplateProvider(templateId).future);
    try {
      final text = await ref.read(documentsRepositoryProvider).renderTemplate(templateId);
      return text.isNotEmpty ? text : tpl.templateText;
    } catch (_) {
      if (tpl.templateText.isNotEmpty) return tpl.templateText;
      rethrow;
    }
  }
}
