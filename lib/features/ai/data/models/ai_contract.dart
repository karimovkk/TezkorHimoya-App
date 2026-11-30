import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/ai/data/file_types.dart';

/// AI yaratgan shartnoma fayli (PDF yoki DOCX).
///
/// Fayl `file_base64` bo'lsa shundan, bo'lmasa `GET /contracts/{id}/file`
/// (Bearer) orqali olinadi. `download_url`/`inline_url` faqat "fayl bor"
/// belgisi — oddiy havola sifatida HECH QACHON ochilmaydi.
/// Web manbasi: `law/lib/api.ts` (`normContract`), `components/ContractCard.tsx`.
class AiContract {
  const AiContract({
    required this.id,
    required this.contractType,
    required this.status,
    required this.downloadUrl,
    required this.mimeType,
    this.inlineUrl,
    this.fileName,
    this.fileBase64,
  });

  final String id;
  final String contractType;
  final String status;
  final String downloadUrl;
  final String? inlineUrl;
  final String? fileName;

  /// Backend yuborgan tur, bo'lmasa fayl nomidan taxmin.
  final String mimeType;
  final String? fileBase64;

  /// Faylni olish mumkinmi.
  bool get hasFile =>
      (fileBase64 ?? '').isNotEmpty || downloadUrl.isNotEmpty || (inlineUrl ?? '').isNotEmpty;

  /// `pdf`, `docx` ... (noma'lum bo'lsa `pdf`, web bilan bir xil).
  String get extension {
    final e = extFromMime(mimeType);
    return e.isEmpty ? 'pdf' : e;
  }

  /// Saqlanadigan fayl nomi.
  String get displayFileName {
    final name = fileName;
    if (name != null && name.isNotEmpty) return name;
    return contractType.isNotEmpty ? '$contractType.$extension' : 'contract.$extension';
  }

  /// snake_case, bo'lmasa camelCase kalit (JS `??` kabi: bo'sh matn ham qiymat).
  factory AiContract.fromJson(Object? v) {
    final d = dict(v);
    final fileName = str(pickDefined(d, const ['file_name', 'fileName']));
    return AiContract(
      id: str(d['id']),
      contractType: str(pickDefined(d, const ['contract_type', 'contractType'])),
      status: str(d['status']),
      downloadUrl: str(pickDefined(d, const ['download_url', 'downloadUrl'])),
      inlineUrl: strOrNull(pickDefined(d, const ['inline_url', 'inlineUrl'])),
      fileName: fileName.isEmpty ? null : fileName,
      mimeType: strOrNull(pickDefined(d, const ['mime_type', 'mimeType'])) ?? mimeFromName(fileName),
      fileBase64: strOrNull(pickDefined(d, const ['file_base64', 'fileBase64'])),
    );
  }

  /// `id` ham, `download_url` ham bo'lmagan elementlar tashlanadi.
  static List<AiContract> listFrom(Object? v) => v is List
      ? v.map(AiContract.fromJson).where((c) => c.id.isNotEmpty || c.downloadUrl.isNotEmpty).toList()
      : const <AiContract>[];
}
