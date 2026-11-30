import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Nazorat ro'yxatidagi band.
class TaskCheckItem {
  const TaskCheckItem({required this.text, this.done = false});

  final String text;
  final bool done;

  TaskCheckItem copyWith({String? text, bool? done}) => TaskCheckItem(text: text ?? this.text, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'text': text, 'done': done};

  /// Band matn (`"…"`) yoki obyekt (`text`/`title`/`label`, `done`/`checked`/`completed`).
  static TaskCheckItem? fromAny(Object? v) {
    if (v is String) return v.trim().isEmpty ? null : TaskCheckItem(text: v.trim());
    final x = dict(v);
    final text = str(pick(x, const ['text', 'title', 'label'])).trim();
    if (text.isEmpty) return null;
    return TaskCheckItem(text: text, done: boolOf(pickDefined(x, const ['done', 'checked', 'completed'])));
  }

  @override
  bool operator ==(Object other) => other is TaskCheckItem && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(text, done);
}

/// Advokatning shaxsiy vazifasi (`GET /tasks/me`). Holatlar: `todo`, `doing`,
/// `review`, `blocked`, `done` (eski nomlar ham keladi — `TaskRules.stageOf`).
/// Maydonlar `payload` ichida ham kelishi mumkin.
///
/// Web: `normTask` (`law/lib/services/backend.ts`).
class WorkTask {
  const WorkTask({
    required this.id,
    required this.title,
    this.status = 'todo',
    this.priority = 'medium',
    this.dueDate = '',
    this.caseId = '',
    this.caseTitle = '',
    this.description = '',
    this.checklist = const [],
    this.createdAt,
    this.updatedAt,
    this.clientUserId = '',
    this.clientName = '',
  });

  final String id;
  final String title;

  /// Backend holati (kichik harflarda).
  final String status;

  /// `high`, `medium`, `low`.
  final String priority;

  /// Muddat — `YYYY-MM-DD` ('' — yo'q).
  final String dueDate;
  final String caseId;
  final String caseTitle;
  final String description;
  final List<TaskCheckItem> checklist;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Bog'langan mijoz (MD 2026-11-26 §1: `client_user_id`, `client_name`; ishsiz ham bo'lishi mumkin).
  final String clientUserId;
  final String clientName;

  int get checkedCount => checklist.where((c) => c.done).length;

  factory WorkTask.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    Object? read(List<String> keys) => pick(j, keys) ?? pick(p, keys);
    final rawCase = j['case'];
    final caseTitle = str(read(const ['case_title', 'caseTitle'])).trim();
    final list = j['checklist'] is List ? j['checklist'] : p['checklist'];
    final due = str(read(const ['due_date', 'dueDate', 'deadline'])).trim();
    return WorkTask(
      id: str(read(const ['id', 'task_id'])).trim(),
      title: str(read(const ['title', 'name'])).trim(),
      status: str(read(const ['status']), 'todo').trim().toLowerCase(),
      priority: str(read(const ['priority']), 'medium').trim().toLowerCase(),
      // `2026-11-25` yoki `2026-11-25T00:00:00Z` — kun qismi (web ham `slice(0, 10)`).
      dueDate: due.length >= 10 ? due.substring(0, 10) : due,
      caseId: str(read(const ['case_id', 'caseId']) ?? (rawCase is Map ? dict(rawCase)['id'] : null)).trim(),
      caseTitle: caseTitle.isNotEmpty
          ? caseTitle
          : (rawCase is Map ? str(pick(dict(rawCase), const ['title', 'case_type', 'name'])) : str(rawCase)).trim(),
      description: str(read(const ['description', 'notes'])).trim(),
      checklist: [for (final c in listOf(list)) ?TaskCheckItem.fromAny(c)],
      createdAt: dateOf(read(const ['created_at', 'createdAt'])),
      updatedAt: dateOf(read(const ['updated_at', 'updatedAt'])),
      clientUserId: str(read(const ['client_user_id', 'clientUserId'])).trim(),
      clientName: str(read(const ['client_name', 'clientName'])).trim(),
    );
  }

  WorkTask copyWith({String? status, List<TaskCheckItem>? checklist}) => WorkTask(
    id: id,
    title: title,
    status: status ?? this.status,
    priority: priority,
    dueDate: dueDate,
    caseId: caseId,
    caseTitle: caseTitle,
    description: description,
    checklist: checklist ?? this.checklist,
    createdAt: createdAt,
    updatedAt: updatedAt,
    clientUserId: clientUserId,
    clientName: clientName,
  );
}
