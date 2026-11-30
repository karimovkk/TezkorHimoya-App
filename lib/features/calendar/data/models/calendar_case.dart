import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Voqeani bog'lash uchun ish (`GET /lawyers/me/cases` qatori): faqat
/// tanlash va nomini ko'rsatish uchun kerakli maydonlar.
class CalendarCase {
  const CalendarCase({
    required this.id,
    required this.title,
    this.number = '',
    this.status = '',
    this.clientUserId = '',
  });

  final String id;

  /// Ish turi yoki sarlavhasi.
  final String title;

  /// `CASE-…` raqami (bo'lmasa `work_id`).
  final String number;
  final String status;

  /// Ish mijozi (platforma foydalanuvchisi; voqeaga taklif qilish uchun).
  final String clientUserId;

  /// Ko'rinadigan nom: sarlavha, bo'lmasa raqam.
  String get label => title.isNotEmpty ? title : number;

  /// Yakunlangan yoki arxivlangan ish.
  bool get closed => const {'completed', 'archived', 'closed', 'done'}.contains(status.toLowerCase());

  factory CalendarCase.fromJson(Map<String, dynamic> j) => CalendarCase(
    id: str(j['id']).trim(),
    title: str(pick(j, const ['title', 'case_type', 'caseType', 'name'])).trim(),
    number: str(pick(j, const ['case_number', 'caseNumber', 'work_id'])).trim(),
    status: str(j['status']).trim(),
    clientUserId: str(pick(j, const ['client_user_id', 'clientUserId'])).trim(),
  );
}
