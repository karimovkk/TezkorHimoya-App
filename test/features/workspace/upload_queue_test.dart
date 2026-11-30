import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_policy.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_picker.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/upload_queue.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_controller.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';

// Yuklash navbati: birin-ketin yuborish, foiz, 413 (xotira), qisman xato va
// "Qayta urinish" (faqat xato bo'lganlar), turi/hajmi mos kelmagani
// yuborilmaydi, yuklangani darhol ro'yxatda, vaqtinchalik nusxalar o'chadi.

void main() {
  late WsFakeApi api;
  late WsFakePicker picker;
  late ProviderContainer c;

  setUp(() {
    api = wsPreviewApi();
    picker = WsFakePicker();
    c = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(api), workspacePickerProvider.overrideWithValue(picker)],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
  });

  Future<void> idle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('uploads one by one into the folder; files appear in the tree; temps removed', () async {
    final tree = c.listen(workspaceProvider(''), (_, _) {});
    addTearDown(tree.close);
    await c.read(workspaceProvider('').future);
    final queue = c.listen(uploadQueueProvider(''), (_, _) {});
    addTearDown(queue.close);
    var n = 0;
    final progress = <double>[];
    // Backend daraxti yuklanganlarni ham qaytaradi (navbat tugagach xotira uchun qayta o'qiladi).
    final uploaded = <Map<String, dynamic>>[];
    api.routes['GET /workspace/tree'] = (_, _) {
      final t = wsPreviewTreeJson();
      return {
        ...t,
        'files': [...t['files'] as List, ...uploaded],
      };
    };
    api.onUpload = (up, onProgress, cancel) async {
      onProgress?.call(0.5);
      progress.add(0.5);
      n++;
      final json = wsFileJson('u-$n', up.files['file']!, folder: up.fields['folder_id'] ?? '');
      uploaded.add(json);
      return json;
    };
    c
        .read(uploadQueueProvider('').notifier)
        .add([wsPicked('a.pdf'), wsPicked('b.docx')], folderId: 'f-contracts', policy: WorkspacePolicy.defaults);
    expect(c.read(uploadQueueProvider('')).running, isTrue);
    await idle();
    final s = c.read(uploadQueueProvider(''));
    expect(s.running, isFalse);
    expect(s.allDone, isTrue);
    expect(s.uploadedInRun, 2);
    expect(api.uploads.map((u) => u.fields['folder_id']), ['f-contracts', 'f-contracts']);
    expect(progress, hasLength(2));
    final files = c.read(workspaceProvider('')).requireValue.files.where((f) => f.id.startsWith('u-'));
    expect(files.map((f) => f.folderId), ['f-contracts', 'f-contracts']);
    expect(picker.discarded, ['a.pdf', 'b.docx']);
  });

  test('413 and network: partial failure; retry sends only the failed ones; bad type never sent', () async {
    final queue = c.listen(uploadQueueProvider('case-7'), (_, _) {});
    addTearDown(queue.close);
    var calls = 0;
    api.onUpload = (up, onProgress, cancel) async {
      calls++;
      if (up.files['file'] == 'big.pdf') throw ApiError(413);
      if (up.files['file'] == 'net.pdf' && calls < 5) throw ApiError.network();
      return wsFileJson('ok-$calls', up.files['file']!);
    };
    final ctrl = c.read(uploadQueueProvider('case-7').notifier)
      ..add(
        [wsPicked('ok.pdf'), wsPicked('big.pdf'), wsPicked('net.pdf'), wsPicked('virus.exe')],
        folderId: '',
        policy: WorkspacePolicy.defaults,
      );
    await idle();
    var s = c.read(uploadQueueProvider('case-7'));
    expect(s.running, isFalse);
    expect(s.failedTasks.map((t) => t.file.name), ['big.pdf', 'net.pdf', 'virus.exe']);
    expect(s.failedTasks.first.overQuota, isTrue);
    expect(s.failedTasks.last.problem, WorkspacePickProblem.type);
    expect(s.failedTasks.last.retryable, isFalse);
    expect(api.uploads.map((u) => u.files['file']), isNot(contains('virus.exe')));
    expect(api.uploads.first.fields, {'case_id': 'case-7'});
    expect(picker.discarded, containsAll(['ok.pdf', 'virus.exe']));
    expect(picker.discarded, isNot(contains('net.pdf')), reason: 'kept for the retry');

    final before = api.uploads.length;
    ctrl.retry();
    await idle();
    s = c.read(uploadQueueProvider('case-7'));
    expect(api.uploads.skip(before).map((u) => u.files['file']), ['big.pdf', 'net.pdf']);
    expect(s.failedTasks.map((t) => t.file.name), ['big.pdf', 'virus.exe'], reason: 'net.pdf went through');
    expect(s.tasks.any((t) => t.file.name == 'ok.pdf'), isFalse, reason: 'done ones are cleared on retry');

    ctrl.dismiss();
    expect(c.read(uploadQueueProvider('case-7')).isEmpty, isTrue);
    expect(picker.discarded, contains('big.pdf'));
  });

  test('too big and empty files are refused before sending', () async {
    final queue = c.listen(uploadQueueProvider(''), (_, _) {});
    addTearDown(queue.close);
    c
        .read(uploadQueueProvider('').notifier)
        .add(
          [wsPicked('huge.pdf', size: 60 * 1024 * 1024), wsPicked('nol.pdf', size: 0)],
          folderId: '',
          policy: WorkspacePolicy.defaults,
        );
    await idle();
    final s = c.read(uploadQueueProvider(''));
    expect(s.failedTasks.map((t) => t.problem), [WorkspacePickProblem.tooBig, WorkspacePickProblem.empty]);
    expect(api.uploads, isEmpty);
    expect(s.anyRetryable, isFalse);
  });

  test('stop: the running upload is cancelled, waiting ones become "stopped"', () async {
    final queue = c.listen(uploadQueueProvider(''), (_, _) {});
    addTearDown(queue.close);
    final gate = Completer<Object?>();
    api.onUpload = (up, onProgress, cancel) => gate.future;
    final ctrl = c.read(uploadQueueProvider('').notifier)
      ..add([wsPicked('a.pdf'), wsPicked('b.pdf'), wsPicked('c.pdf')], folderId: '', policy: WorkspacePolicy.defaults);
    await idle();
    expect(c.read(uploadQueueProvider('')).current?.file.name, 'a.pdf');
    // Ikkitadan yuklanadi (UploadQueue.concurrency).
    expect(api.uploads, hasLength(2));
    ctrl.stop();
    gate.completeError(ApiError.aborted());
    await idle();
    final s = c.read(uploadQueueProvider(''));
    expect(s.running, isFalse);
    expect(s.failedTasks.every((t) => t.stopped && t.retryable), isTrue);
    expect(api.uploads, hasLength(2), reason: 'c.pdf was never sent');
  });
}
