import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'package:tezkor_himoya_app/features/documents/data/documents_repository.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_template.dart';

/// Shablon tafsiloti: `GET /document-templates/{id}` (404 — topilmadi).
final docTemplateProvider = AsyncNotifierProvider.autoDispose.family<DocTemplateController, DocTemplate, String>(
  DocTemplateController.new,
);

class DocTemplateController extends AsyncNotifier<DocTemplate> {
  DocTemplateController(this.templateId);

  final String templateId;

  @override
  Future<DocTemplate> build() => ref.watch(documentsRepositoryProvider).template(templateId);
}

/// Ko'ruvchi uchun shablonning asl Word nusxasi (belgilarsiz DOCX, Bearer) —
/// sahifa holatiga tegmaydi. Hisobga ochiq bo'lmasa (402/403) yoki fayl
/// yo'q bo'lsa — xato tashlanadi, ko'ruvchi matnli namunaga qaytadi.
final docTemplateFilesProvider = Provider<DocTemplateFiles>(
  (ref) => DocTemplateFiles(ref.watch(documentsRepositoryProvider)),
);

class DocTemplateFiles {
  const DocTemplateFiles(this._repo);

  final DocumentsRepository _repo;

  Future<DownloadedFile> original(String templateId) => _repo.cleanTemplateFile(templateId);
}
