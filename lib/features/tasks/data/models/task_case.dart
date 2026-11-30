import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Vazifani bog'lash uchun ish (`GET /lawyers/me/cases` qatori).
class TaskCase {
  const TaskCase({required this.id, required this.title, this.number = '', this.status = '', this.clientUserId = ''});

  final String id;

  /// Ish turi yoki sarlavhasi.
  final String title;

  /// `CASE-…` raqami (bo'lmasa `work_id`).
  final String number;
  final String status;

  /// Ish kimniki (`client_user_id`) — mijoz tanlanganda ishlari shu bo'yicha ajratiladi.
  final String clientUserId;

  /// Ko'rinadigan nom: sarlavha, bo'lmasa raqam.
  String get label => title.isNotEmpty ? title : number;

  /// Yakunlangan yoki arxivlangan ish.
  bool get closed => const {'completed', 'archived', 'closed', 'done'}.contains(status.toLowerCase());

  factory TaskCase.fromJson(Map<String, dynamic> j) => TaskCase(
    id: str(j['id']).trim(),
    title: str(pick(j, const ['title', 'case_type', 'caseType', 'name'])).trim(),
    number: str(pick(j, const ['case_number', 'caseNumber', 'work_id'])).trim(),
    status: str(j['status']).trim(),
    clientUserId: str(pick(j, const ['client_user_id', 'clientUserId', 'client_id'])).trim(),
  );
}

/// Vazifa uchun mijoz (`GET /lawyers/me/clients` qatori): id — ishlardagi `client_user_id` bilan bir xil.
class TaskClient {
  const TaskClient({required this.id, required this.name});

  final String id;
  final String name;

  static TaskClient? fromJson(Map<String, dynamic> j) {
    final inner = dict(j['client']);
    final id = str(pick(j, const ['id', 'client_id', 'user_id', 'client_user_id']) ?? inner['id']).trim();
    final name = str(pick(j, const ['name', 'full_name', 'client_name']) ?? pick(inner, const ['name', 'full_name']))
        .trim();
    return id.isEmpty ? null : TaskClient(id: id, name: name);
  }
}
