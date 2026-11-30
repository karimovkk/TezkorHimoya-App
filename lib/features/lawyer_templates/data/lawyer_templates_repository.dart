import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/lawyer_templates/data/lawyer_templates_api.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_category.dart';
import 'package:tezkor_himoya_app/features/lawyer_templates/data/models/template_page.dart';

final lawyerTemplatesRepositoryProvider = Provider<LawyerTemplatesRepository>(
  (ref) => LawyerTemplatesRepository(LawyerTemplatesApi(ref.watch(apiClientProvider))),
);

/// JSON → modellar.
class LawyerTemplatesRepository {
  const LawyerTemplatesRepository(this._api);

  final LawyerTemplatesApi _api;

  Future<List<TemplateCategory>> categories() async => TemplateCategory.listFromBody(await _api.categories());

  Future<TemplatePage> catalog({String category = '', String query = '', int offset = 0}) async =>
      TemplatePage.fromJson(await _api.catalog(category: category, query: query, offset: offset));

  Future<DownloadedFile> file(String id) => _api.file(id);
}
