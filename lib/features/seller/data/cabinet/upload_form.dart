import 'package:dio/dio.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/upload_file.dart';

/// Multipart forma: `file` + qo'shimcha matn maydonlari. `ApiClient.upload`
/// har urinishda yangi forma so'raydi, shuning uchun funksiya sifatida
/// beriladi. MIME turi fayl nomidan aniqlanadi.
FormData uploadForm(UploadFile file, {Map<String, String> fields = const {}}) {
  final path = file.path;
  final part = path != null
      ? MultipartFile.fromFileSync(path, filename: file.name)
      : MultipartFile.fromBytes(file.bytes ?? const <int>[], filename: file.name);
  return FormData.fromMap({...fields, 'file': part});
}
