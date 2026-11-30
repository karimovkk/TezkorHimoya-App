import 'package:file_picker/file_picker.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Qurilmadan bitta fayl tanlaydi ([extensions] — nuqtasiz, bo'sh — istalgan).
Future<UploadFile?> pickUploadFile({List<String> extensions = const []}) async {
  // Ilova qulfi turganda tizim oynasi ochilmaydi (qulf ustida chiqardi).
  if (AppLockTrip.blocking) return null;
  AppLockTrip.expectReturn();
  final f = await FilePicker.pickFile(
    type: extensions.isEmpty ? FileType.any : FileType.custom,
    allowedExtensions: extensions.isEmpty ? null : extensions,
  );
  return f == null ? null : _toUpload(f);
}

/// Bir nechta fayl tanlaydi.
Future<List<UploadFile>> pickUploadFiles({List<String> extensions = const []}) async {
  if (AppLockTrip.blocking) return const [];
  AppLockTrip.expectReturn();
  final list = await FilePicker.pickFiles(
    type: extensions.isEmpty ? FileType.any : FileType.custom,
    allowedExtensions: extensions.isEmpty ? null : extensions,
  );
  return [for (final f in list) await _toUpload(f)];
}

Future<UploadFile> _toUpload(PlatformFile f) async {
  final path = f.path;
  final size = f.lengthSync() ?? await f.length() ?? 0;
  return UploadFile(name: f.name, size: size, path: path, bytes: path == null ? await f.readAsBytes() : null);
}
