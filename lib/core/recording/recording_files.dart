import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/recording/recording_format.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';

/// Yozuv faylini tinglash (tizim ilovasida) va ulashish — [FileOpener] orqali
/// (nusxa vaqtinchalik papkada, ilova qulfi hisobga olinadi). Testlarda soxtasi.
class RecordingFiles {
  const RecordingFiles();

  /// Ochadigan ilova topilmasa yoki fayl yo'q bo'lsa — false.
  Future<bool> open(String path, {required String name}) => FileOpener.openPath(path, name: name);

  /// Ulashish oynasi ochilmasa — false.
  Future<bool> share(String path, {required String name}) =>
      FileOpener.sharePath(path, name: name, mime: RecordingFormat.mime);

  /// Tinglash uchun olingan nusxalar o'chiriladi (ro'yxat yopildi).
  Future<void> dropCopies() => FileOpener.dropPathCopies();
}

final recordingFilesProvider = Provider<RecordingFiles>((ref) => const RecordingFiles());
