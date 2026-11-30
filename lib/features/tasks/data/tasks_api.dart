import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Advokatning shaxsiy vazifalari (ish doskasi).
///
/// Web: `listMyTasks`, `createTask`, `updateTask`, `updateTaskStatus`,
/// `deleteTask`, `getMyCases` (`law/lib/services/backend.ts`).
class TasksApi {
  const TasksApi(this._api);

  final ApiClient _api;

  static String _id(String id) => Uri.encodeComponent(id);

  /// `GET /tasks/me`.
  Future<dynamic> list() => _api.get('/tasks/me');

  /// `POST /tasks`.
  Future<dynamic> create(Map<String, dynamic> body) => _api.post('/tasks', body: body);

  /// `PATCH /tasks/{id}` — qisman yangilash (nom, muhimlik, muddat, ish,
  /// tavsif, nazorat ro'yxati).
  Future<dynamic> update(String id, Map<String, dynamic> body) => _api.patch('/tasks/${_id(id)}', body: body);

  /// `PATCH /tasks/{id}/status` `{status}`.
  Future<dynamic> status(String id, String status) => _api.patch('/tasks/${_id(id)}/status', body: {'status': status});

  /// `DELETE /tasks/{id}`.
  Future<dynamic> delete(String id) => _api.delete('/tasks/${_id(id)}');

  /// `GET /lawyers/me/cases` — vazifani ishga bog'lash uchun.
  Future<dynamic> cases() => _api.get('/lawyers/me/cases');

  /// `GET /lawyers/me/clients` — vazifani mijozga bog'lash (mijoz → uning ishi).
  Future<dynamic> clients() => _api.get('/lawyers/me/clients');
}
