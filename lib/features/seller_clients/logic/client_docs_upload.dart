import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_names.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folders.dart';
import 'package:tezkor_himoya_app/core/workspace/workspace_upload.dart';

/// Holatga oid hujjatlar (2026-11-28, egasi: "holatga oid hujjatlarni biriktirish qo'shish kerak"): mijoz
/// saqlangach uning «Fayllarim»dagi papkasi topiladi yoki yaratiladi ([ClientFoldersController.folderFor]) va
/// fayllar bittadan `POST /workspace/files/upload` bilan o'sha papkaga yuklanadi — mijoz kartasidagi «Fayllar»da
/// ko'rinadi. Yuklangan faylning vaqtinchalik nusxasi (skan, galereya) o'chiriladi; yuklanmay qolganlari
/// qaytariladi (forma ularni «Fayllarim»ga qo'lda yuklashni taklif qiladi — skan yo'qolmasin).
final clientDocsUploaderProvider = Provider<ClientDocsUploader>(ClientDocsUploader.new);

class ClientDocsUploader {
  ClientDocsUploader(this._ref);

  final Ref _ref;

  /// [onFile] — navbatdagi fayl tugaganda (1, 2, …). Natija — yuklanmay qolgan fayllar.
  Future<List<PickedDocFile>> upload({
    required String clientId,
    required String name,
    required List<PickedDocFile> files,
    void Function(int done)? onFile,
  }) async {
    if (files.isEmpty) return const [];
    String? folder;
    if (clientId.isNotEmpty) {
      try {
        folder = await _ref
            .read(clientFoldersProvider.notifier)
            .folderFor(ClientFolderTarget(id: clientId, name: name));
      } catch (_) {
        folder = null;
      }
    }
    if (folder == null || folder.isEmpty) return files;
    final api = _ref.read(apiClientProvider);
    final picker = _ref.read(docPickerProvider);
    final failed = <PickedDocFile>[];
    for (final (i, f) in files.indexed) {
      try {
        await WorkspaceUpload.toFolder(api, f, folderId: folder);
        unawaited(picker.discard(f));
      } catch (_) {
        failed.add(f);
      }
      onFile?.call(i + 1);
    }
    return failed;
  }
}
