import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';

/// Vazifa formasi (`POST /tasks`, `PATCH /tasks/{id}`).
///
/// Web: `TaskInput`, `createTask`, `updateTask` (`law/lib/services/backend.ts`).
class TaskInput {
  const TaskInput({
    required this.title,
    this.priority = 'medium',
    this.dueDate = '',
    this.caseId = '',
    this.caseTitle = '',
    this.description = '',
    this.checklist = const [],
    this.clearDue = false,
    this.clearCase = false,
    this.clientUserId = '',
    this.clearClient = false,
  });

  /// Eng ko'p uzunliklar (web forma cheklovlari).
  static const titleMax = 200;
  static const descriptionMax = 2000;

  final String title;
  final String priority;

  /// `YYYY-MM-DD` ('' — yuborilmaydi).
  final String dueDate;
  final String caseId;
  final String caseTitle;
  final String description;
  final List<TaskCheckItem> checklist;

  /// Tahrirda muddat olib tashlandi — `due_date: null` yuboriladi.
  final bool clearDue;

  /// Tahrirda ish bilan bog'lanish olib tashlandi — `case_id: null` yuboriladi.
  final bool clearCase;

  /// Mijoz (MD 2026-11-26 §1: `client_user_id`; ishsiz ham). '' — yuborilmaydi.
  final String clientUserId;

  /// Tahrirda mijoz bog'lanishi olib tashlandi — `client_user_id: null`.
  final bool clearClient;

  /// Yangi vazifa: bo'sh maydonlar yuborilmaydi.
  Map<String, dynamic> toCreateJson() => {
    'title': title.trim(),
    'priority': priority,
    if (dueDate.isNotEmpty) 'due_date': dueDate,
    if (caseId.trim().isNotEmpty) 'case_id': caseId.trim(),
    if (caseTitle.trim().isNotEmpty) 'case_title': caseTitle.trim(),
    if (clientUserId.trim().isNotEmpty) 'client_user_id': clientUserId.trim(),
    if (description.trim().isNotEmpty) 'description': description.trim(),
    'checklist': [for (final c in _items) c.toJson()],
  };

  /// Tahrir: matn maydonlari doim yuboriladi (bo'shatilgani — `""`, web
  /// ish stoli kabi), olib tashlangan muddat va ish bog'lanishi — `null`;
  /// shunda eski qiymat qolib ketmaydi.
  Map<String, dynamic> toUpdateJson() => {
    'title': title.trim(),
    'priority': priority,
    if (dueDate.isNotEmpty) 'due_date': dueDate else if (clearDue) 'due_date': null,
    if (caseId.trim().isNotEmpty) 'case_id': caseId.trim() else if (clearCase) 'case_id': null,
    // Boshqa mijozga o'tsa — eski ish shu so'rovda olib tashlanadi (clearCase), aralashmaydi.
    if (clientUserId.trim().isNotEmpty)
      'client_user_id': clientUserId.trim()
    else if (clearClient)
      'client_user_id': null,
    'case_title': caseTitle.trim(),
    'description': description.trim(),
    'checklist': [for (final c in _items) c.toJson()],
  };

  /// Bo'sh bandlar tashlanadi, matn qirqiladi.
  List<TaskCheckItem> get _items => [
    for (final c in checklist)
      if (c.text.trim().isNotEmpty) TaskCheckItem(text: c.text.trim(), done: c.done),
  ];
}
