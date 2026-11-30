import 'package:dio/dio.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';

/// Multipart forma: fayl ([field] nomi bilan) + matn maydonlari. `ApiClient.upload`
/// har urinishda yangi forma so'raydi, shuning uchun funksiya sifatida beriladi.
FormData workForm(WorkUpload file, {String field = 'file', Map<String, String> fields = const {}}) {
  final path = file.path;
  final part = path != null
      ? MultipartFile.fromFileSync(path, filename: file.name)
      : MultipartFile.fromBytes(file.bytes ?? const <int>[], filename: file.name);
  return FormData.fromMap({...fields, field: part});
}
