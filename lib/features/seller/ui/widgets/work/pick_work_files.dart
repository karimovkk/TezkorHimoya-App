import 'package:file_picker/file_picker.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';

/// Qurilmadan fayl(lar) tanlash. [extensions] — nuqtasiz (`docx`), bo'sh —
/// istalgan; [images] — faqat rasmlar.
Future<List<WorkUpload>> pickWorkFiles({
  List<String> extensions = const [],
  bool images = false,
  bool multiple = true,
}) async {
  final type = images ? FileType.image : (extensions.isEmpty ? FileType.any : FileType.custom);
  final allowed = images || extensions.isEmpty ? null : extensions;
  final List<PlatformFile> picked;
  // Ilova qulfi turganda tizim oynasi ochilmaydi (qulf ustida chiqardi).
  if (AppLockTrip.blocking) return const [];
  AppLockTrip.expectReturn();
  if (multiple) {
    picked = await FilePicker.pickFiles(type: type, allowedExtensions: allowed);
  } else {
    final one = await FilePicker.pickFile(type: type, allowedExtensions: allowed);
    picked = one == null ? const [] : [one];
  }
  return [for (final f in picked) await _toUpload(f)];
}

Future<WorkUpload> _toUpload(PlatformFile f) async {
  final path = f.path;
  final size = f.lengthSync() ?? await f.length() ?? 0;
  return WorkUpload(name: f.name, size: size, path: path, bytes: path == null ? await f.readAsBytes() : null);
}
