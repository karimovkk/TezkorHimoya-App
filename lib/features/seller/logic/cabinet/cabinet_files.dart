import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/api_path.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_providers.dart';

/// Himoyalangan fayllarni (dalil, guvohnoma) Bearer bilan yuklab ochish.
final cabinetFilesProvider = Provider<CabinetFiles>(CabinetFiles.new);

class CabinetFiles {
  CabinetFiles(this._ref);

  final Ref _ref;

  /// [url] — server bergan havola (begona domen bo'lsa [fallbackPath]).
  /// Ochib bo'lmasa false; tarmoq xatosi chaqiruvchiga tashlanadi.
  Future<bool> open(String url, {required String fallbackPath, String name = 'file'}) async {
    final file = await _ref.read(cabinetRepositoryProvider).download(apiPathOf(url, fallbackPath));
    return FileOpener.open(file, fallbackName: name);
  }
}
