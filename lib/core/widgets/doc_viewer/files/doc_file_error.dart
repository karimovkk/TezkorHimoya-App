import 'package:tezkor_himoya_app/core/network/api_error.dart';

/// Nima uchun faylni ko'ruvchida ochib bo'lmadi.
enum DocFileProblem {
  /// Tur qo'llab-quvvatlanmaydi (eski `.doc`, tizimda PDF chizuvchi yo'q).
  unsupported,

  /// Parol bilan himoyalangan (shifrlangan PDF yoki Word).
  encrypted,

  /// Fayl buzilgan yoki ichi aytilgan turga mos emas.
  damaged,

  /// Juda katta (ichidagi XML ruxsat etilgan hajmdan oshadi).
  tooLarge,
}

/// Faylni ko'ruvchida ochib bo'lmadi (PDF/DOCX o'quvchilari tashlaydi).
///
/// `ApiError` 415 ("Unsupported Media Type") sifatida: ko'ruvchining xato
/// holati (`ErrorView` → `errorText`) shu bilan "Fayl turi qo'llab-quvvatlanmaydi
/// yoki fayl buzilgan." deydi; pastki paneldagi "Ulashish" faylni boshqa
/// ilovada ochish imkonini qoldiradi. Matn va kod tashqariga chiqmaydi.
class DocFileException extends ApiError {
  DocFileException(this.problem) : super(415, code: 'doc_file_${problem.name}');

  final DocFileProblem problem;

  @override
  String toString() => 'DocFileException(${problem.name})';
}
