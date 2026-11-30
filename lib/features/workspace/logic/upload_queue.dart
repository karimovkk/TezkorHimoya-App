import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_picker.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_controller.dart';

enum UploadStatus { waiting, uploading, done, failed }

/// Navbatdagi bitta fayl.
@immutable
class UploadTask {
  const UploadTask({
    required this.id,
    required this.file,
    required this.folderId,
    this.status = UploadStatus.waiting,
    this.progress = 0,
    this.error,
    this.problem,
    this.result,
  });

  final int id;
  final PickedDocFile file;

  /// Qaysi papkaga ('' — eng yuqori daraja).
  final String folderId;
  final UploadStatus status;

  /// 0..1 (faqat [UploadStatus.uploading] da).
  final double progress;

  /// Yuklash xatosi (`ApiError`: 413 — xotira to'ldi, 0 — internet yo'q).
  final Object? error;

  /// Yuborilmasdan oldin topilgan muammo (turi, hajmi) — qayta urinib bo'lmaydi.
  final WorkspacePickProblem? problem;

  /// Yuklangan fayl (backend javobi; [UploadStatus.done] da).
  final WorkspaceFile? result;

  bool get failed => status == UploadStatus.failed;

  /// "Qayta urinish" bilan yana yuborsa bo'ladi.
  bool get retryable => failed && problem == null;

  /// Xotira chegarasi (413).
  bool get overQuota => error is ApiError && (error! as ApiError).status == 413;

  /// Foydalanuvchi "To'xtatish"ni bosgan.
  bool get stopped => error is ApiError && (error! as ApiError).isAborted;

  UploadTask copyWith({
    UploadStatus? status,
    double? progress,
    Object? error,
    bool clearError = false,
    WorkspaceFile? result,
  }) => UploadTask(
    id: id,
    file: file,
    folderId: folderId,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    error: clearError ? null : (error ?? this.error),
    problem: problem,
    result: result ?? this.result,
  );
}

@immutable
class UploadQueueState {
  const UploadQueueState({this.tasks = const [], this.uploadedInRun = 0});

  final List<UploadTask> tasks;

  /// Shu yurishda muvaffaqiyatli yuklanganlar (tugagach xabar uchun).
  final int uploadedInRun;

  bool get isEmpty => tasks.isEmpty;
  bool get running => tasks.any((t) => t.status == UploadStatus.waiting || t.status == UploadStatus.uploading);
  int get total => tasks.length;
  int get doneCount => tasks.where((t) => t.status == UploadStatus.done).length;
  List<UploadTask> get failedTasks => [
    for (final t in tasks)
      if (t.failed) t,
  ];
  bool get anyRetryable => tasks.any((t) => t.retryable);
  UploadTask? get current {
    for (final t in tasks) {
      if (t.status == UploadStatus.uploading) return t;
    }
    return null;
  }

  /// Hammasi yuklandi (xato yo'q, navbat tugagan).
  bool get allDone => tasks.isNotEmpty && tasks.every((t) => t.status == UploadStatus.done);

  /// Shu navbatda yuklangan fayllar (backend javobi bilan).
  List<WorkspaceFile> get uploadedFiles => [
    for (final t in tasks)
      if (t.status == UploadStatus.done && t.result != null) t.result!,
  ];
}

/// Yuklash navbati ([caseId] bo'yicha): fayllar birin-ketin yuboriladi
/// (`POST /workspace/files/upload`, foiz bilan), yuklangani darhol ro'yxatga
/// qo'shiladi. Turi yoki hajmi to'g'ri kelmagani yuborilmaydi (sababi bilan);
/// 413 — "Xotira chegarasi to'ldi"; xato bo'lganlar "Qayta urinish" bilan
/// yana yuboriladi. Navbat ishlab turganda sahifadan chiqilsa ham davom etadi
/// (provayder tirik turadi); tugagach xotira soni yangilanadi.
///
/// Skan va tanlagich nusxalari (vaqtinchalik papkada) yuklangach yoki navbat
/// yopilganda o'chiriladi.
final uploadQueueProvider = NotifierProvider.autoDispose.family<UploadQueue, UploadQueueState, String>(UploadQueue.new);

class UploadQueue extends Notifier<UploadQueueState> {
  UploadQueue(this.caseId);

  final String caseId;

  KeepAliveLink? _alive;
  final _cancels = <CancelToken>{};

  /// Bir vaqtda yuklanadigan fayllar (2026-11-26, egasi: "yuklash tezligini tekshir"): ko'p kichik fayl (surat,
  /// hujjat) ketma-ket emas, ikkitadan ketadi — tarmoq kutishi ikki baravar kam; katta fayllar kanalni bo'lishadi.
  static const concurrency = 2;
  bool _pumping = false;
  int _seq = 0;

  /// Hali yuklanmagan fayllarning vaqtinchalik nusxalari (yopilganda o'chiriladi).
  final _temps = <PickedDocFile>{};

  @override
  UploadQueueState build() {
    final picker = ref.read(workspacePickerProvider);
    final temps = _temps;
    ref.onDispose(() {
      for (final c in [..._cancels]) {
        c.cancel();
      }
      for (final f in temps) {
        unawaited(picker.discard(f));
      }
      temps.clear();
    });
    return const UploadQueueState();
  }

  WorkspacePicker get _picker => ref.read(workspacePickerProvider);

  /// Fayllarni navbatga qo'shadi va yuborishni boshlaydi. Qoidaga mos
  /// kelmaganlari darhol "yuklanmadi" bo'ladi (nusxasi o'chiriladi). `.oga`
  /// — `.ogg` nomi bilan yuboriladi (backend ruxsat ro'yxati, MOBILE STT §3).
  void add(List<PickedDocFile> picked, {required String folderId, required WorkspacePolicy policy}) {
    if (picked.isEmpty) return;
    final files = [for (final f in picked) _uploadName(f)];
    // Oldingi yurishdan qolgan muvaffaqiyatlilar tozalanadi.
    final kept = [
      for (final t in state.tasks)
        if (t.status != UploadStatus.done) t,
    ];
    final added = <UploadTask>[];
    for (final f in files) {
      final problem = policy.check(ext: f.ext, size: f.size);
      if (problem != null) {
        unawaited(_picker.discard(f));
      } else {
        _temps.add(f);
      }
      added.add(
        UploadTask(
          id: ++_seq,
          file: f,
          folderId: folderId,
          status: problem == null ? UploadStatus.waiting : UploadStatus.failed,
          problem: problem,
        ),
      );
    }
    state = UploadQueueState(tasks: [...kept, ...added], uploadedInRun: state.running ? state.uploadedInRun : 0);
    unawaited(_pump());
  }

  /// Xato bo'lganlarni (turi/hajmi muammolisidan tashqari) yana yuboradi.
  void retry() {
    if (!state.anyRetryable) return;
    final tasks = <UploadTask>[];
    for (final t in state.tasks) {
      if (t.status == UploadStatus.done) continue;
      tasks.add(t.retryable ? t.copyWith(status: UploadStatus.waiting, progress: 0, clearError: true) : t);
    }
    state = UploadQueueState(tasks: tasks, uploadedInRun: state.running ? state.uploadedInRun : 0);
    unawaited(_pump());
  }

  /// Hozirgi yuklashni va navbatni to'xtatadi (qolganlari — "to'xtatildi", qayta yuborsa bo'ladi).
  void stop() {
    final aborted = ApiError.aborted();
    state = UploadQueueState(
      tasks: [
        for (final t in state.tasks)
          t.status == UploadStatus.waiting ? t.copyWith(status: UploadStatus.failed, error: aborted) : t,
      ],
      uploadedInRun: state.uploadedInRun,
    );
    for (final c in [..._cancels]) {
      c.cancel();
    }
  }

  /// Navbatni yopadi: yuklanmaganlarning nusxalari o'chiriladi.
  void dismiss() {
    if (state.running) return;
    for (final t in state.tasks) {
      if (t.status != UploadStatus.done) {
        _temps.remove(t.file);
        unawaited(_picker.discard(t.file));
      }
    }
    state = const UploadQueueState();
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    _alive ??= ref.keepAlive();
    try {
      await Future.wait([for (var i = 0; i < concurrency; i++) _worker()]);
    } finally {
      _pumping = false;
      if (ref.mounted) {
        if (ref.read(workspaceProvider(caseId).exists)) {
          unawaited(ref.read(workspaceProvider(caseId).notifier).afterUploads());
        }
        _alive?.close();
        _alive = null;
      }
    }
  }

  /// Navbatdan keyingi kutayotgan faylni oladi (darhol "yuklanmoqda" — boshqa ishchi olmaydi) va yuklaydi.
  Future<void> _worker() async {
    final repo = ref.read(workspaceRepositoryProvider);
    while (ref.mounted) {
      UploadTask? next;
      for (final t in state.tasks) {
        if (t.status == UploadStatus.waiting) {
          next = t;
          break;
        }
      }
      if (next == null) return;
      final task = next;
      _set(task.id, (t) => t.copyWith(status: UploadStatus.uploading, progress: 0, clearError: true));
      final cancel = CancelToken();
      _cancels.add(cancel);
      var last = 0.0;
      try {
        final file = await repo.upload(
          task.file,
          folderId: task.folderId,
          caseId: caseId,
          cancelToken: cancel,
          onProgress: (p) {
            // Har foizda emas — 2 % qadam bilan (kadrlar tejaladi).
            if (!ref.mounted || (p < 1 && p - last < 0.02)) return;
            last = p;
            _set(task.id, (t) => t.status == UploadStatus.uploading ? t.copyWith(progress: p) : t);
          },
        );
        if (!ref.mounted) return;
        if (ref.read(workspaceProvider(caseId).exists)) {
          ref.read(workspaceProvider(caseId).notifier).addFile(file, folderId: task.folderId);
        }
        // Bitta yangilanish: "tugadi" holati va son birga (tinglovchi to'g'ri sonni ko'rsin).
        _set(task.id, (t) => t.copyWith(status: UploadStatus.done, progress: 1, result: file), uploaded: 1);
        _temps.remove(task.file);
        unawaited(_picker.discard(task.file));
      } catch (e) {
        if (!ref.mounted) return;
        _set(task.id, (t) => t.copyWith(status: UploadStatus.failed, progress: 0, error: e));
      } finally {
        _cancels.remove(cancel);
      }
    }
  }

  /// Backend `.oga` ni qabul qilmaydi — o'sha fayl `.ogg` nomi bilan (mazmuni bir xil).
  static PickedDocFile _uploadName(PickedDocFile f) {
    if (f.ext != 'oga') return f;
    final base = f.name.substring(0, f.name.length - 4);
    return PickedDocFile(path: f.path, name: '$base.ogg', size: f.size, source: f.source, pages: f.pages);
  }

  void _set(int id, UploadTask Function(UploadTask t) change, {int uploaded = 0}) {
    state = UploadQueueState(
      tasks: [for (final t in state.tasks) t.id == id ? change(t) : t],
      uploadedInRun: state.uploadedInRun + uploaded,
    );
  }
}
