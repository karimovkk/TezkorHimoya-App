import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_progress.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/order_checklist.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/checklist_rules.dart';

void main() {
  group('ChecklistItem.fromJson', () {
    test('to\'liq band: holat, talablar, dalillar, sabab', () {
      final i = ChecklistItem.fromJson({
        'item_id': 'it-1',
        'key': 'review_contract',
        'executor_title': 'Shartnomani tekshirish',
        'hint': 'Har bir bandni',
        'status': 'Completed',
        'is_required': true,
        'comment_required': true,
        'file_required': true,
        'image_required': false,
        'verification_methods': ['checkbox', 'comment', 'FILE', 'video'],
        'skip_reason': 'Kerak emas',
        'attachments': [
          {'file_id': 'f1', 'filename': 'a.pdf', 'download_url': '/x/f1'},
          {'name': 'bo\'sh'},
        ],
        'photos': ['p1'],
        'position': '2',
        'completed_at': '2026-11-12T10:00:00Z',
      });
      expect(i.id, 'it-1');
      expect(i.ref, 'it-1');
      expect(i.key, 'review_contract');
      expect(i.title, 'Shartnomani tekshirish');
      expect(i.description, 'Har bir bandni');
      expect(i.status, ChecklistStatus.done);
      expect(i.required, isTrue);
      expect(i.commentRequired, isTrue);
      expect(i.fileRequired, isTrue);
      expect(i.verificationMethods, ['checkbox', 'comment', 'file']);
      expect(i.skipAllowed, isTrue, reason: 'verification_methods shakli bor');
      expect(i.comment, 'Kerak emas');
      expect(i.files.single.id, 'f1');
      expect(i.images.single.id, 'p1');
      expect(i.sortOrder, 2);
      expect(i.updatedAt, DateTime.utc(2026, 11, 12, 10));
    });

    test('mijoz ko\'rinishi: client_title, show_*_to_client', () {
      final staged = ChecklistItem.fromJson({
        'id': 'a',
        'title': 'Xavfli bandlarni belgilash',
        'client_title': 'Shartnoma xavflari tahlili',
        'show_comment_to_client': true,
        'show_files_to_client': false,
      });
      expect(staged.clientName, 'Shartnoma xavflari tahlili');
      expect(staged.showToClient, (comment: true, images: false, files: false));
      final plain = ChecklistItem.fromJson({'id': 'b', 'title': 'X'});
      expect(plain.showToClient, isNull, reason: 'the item does not say');
      final legacy = ChecklistItem.fromJson({'id': 'c', 'title': 'Y', 'client_title': 'Y'});
      expect(legacy.clientName, '', reason: 'same wording — nothing to show');
      expect(ChecklistItem.fromJson({'id': 'd', 'client_title': 'Mijozga'}).title, 'Mijozga');
    });

    test('kalitdan id, skip va holat qoidalari', () {
      final i = ChecklistItem.fromJson({'key': 'k2', 'name': 'Band', 'required': true, 'status': 'skipped'});
      expect(i.id, 'k2');
      expect(i.ref, 'k2');
      expect(i.status, ChecklistStatus.skipped);
      expect(i.skipAllowed, isFalse);
      expect(ChecklistItem.fromJson({'title': 'x', 'can_skip': true, 'required': true}).skipAllowed, isTrue);
      expect(ChecklistStatus.of('in_review'), ChecklistStatus.pending);
    });
  });

  test('ChecklistProgress: son, obyekt, yuqori daraja va bandlar', () {
    final items = [
      ChecklistItem.fromJson({'id': 'a', 'title': 'A', 'status': 'done', 'required': true}),
      ChecklistItem.fromJson({'id': 'b', 'title': 'B', 'required': true}),
    ];
    final derived = ChecklistProgress.ofItems(items);
    expect(derived.done, 1);
    expect(derived.requiredTotal, 2);
    expect(derived.percent, 50);
    expect(ChecklistProgress.parse(75, items).percent, 75);
    final top = ChecklistProgress.parse(null, items, {'completed_count': 3, 'total_count': 5, 'progress_percent': 60});
    expect(top.done, 3);
    expect(top.total, 5);
    expect(top.percent, 60);
    final obj = ChecklistProgress.parse({
      'completed': 2,
      'total_count': 4,
      'required_completed': 1,
      'percentage': 50,
    }, items);
    expect(obj.done, 2);
    expect(obj.requiredDone, 1);
    expect(ChecklistProgress.ofRow({'done_count': 2, 'total': 3})!.total, 3);
    expect(ChecklistProgress.ofRow({}), isNull);
    expect(ChecklistProgress.ofRow(40)!.percent, 40);
  });

  group('ChecklistUpload.tryParse', () {
    test('obyekt: yo\'l, maydon, cheklov, MB', () {
      final u = ChecklistUpload.tryParse({
        'upload_url': 'https://lexgo.api.cognilabs.org/secure-chats/r1/messages/upload',
        'method': 'put',
        'field_name': 'attachment',
        'form_fields': {'message_type': 'file', 'n': 1, 'bad': {}},
        'max_file_size_mb': 5,
        'allowed_mime_types': ['application/pdf'],
      })!;
      expect(u.url, '/secure-chats/r1/messages/upload');
      expect(u.method, 'PUT');
      expect(u.field, 'attachment');
      expect(u.fields, {'message_type': 'file', 'n': '1'});
      expect(u.maxBytes, 5 * 1024 * 1024);
      expect(u.accept, ['application/pdf']);
      expect(u.isSecureChatUpload, isTrue);
    });

    test('matn va xavfli yo\'llar', () {
      expect(ChecklistUpload.tryParse('/marketplace/uploads')!.field, 'file');
      expect(ChecklistUpload.tryParse('/a/../b'), isNull);
      expect(ChecklistUpload.tryParse({'url': ''}), isNull);
    });
  });

  test('OrderChecklist: ichki checklist, tartib va withItem', () {
    final c = OrderChecklist.fromJson({
      'checklist': {
        'order_id': 'mo-1',
        'items': [
          {'id': 'b', 'title': 'B', 'sort_order': 2},
          {'id': 'a', 'title': 'A', 'sort_order': 1, 'status': 'done'},
          {'title': ''},
        ],
        'progress': {'done': 1, 'total': 2},
        'file_upload': '/marketplace/orders/mo-1/files',
        'snapshot_locked': true,
      },
    });
    expect(c.orderId, 'mo-1');
    expect(c.items.map((i) => i.id), ['a', 'b']);
    expect(c.progress.total, 2);
    expect(c.upload!.url, '/marketplace/orders/mo-1/files');
    expect(c.snapshotLocked, isTrue);
    final next = c.withItem(ChecklistItem.fromJson({'id': 'b', 'title': 'B', 'sort_order': 2, 'status': 'done'}));
    expect(next.progress.done, 2);
    expect(
      OrderChecklist.fromJson([
        {'id': 'x', 'title': 'X'},
      ], orderId: 'o').items.single.id,
      'x',
    );
  });

  group('checklist qoidalari', () {
    final required = ChecklistItem.fromJson({
      'id': 'r',
      'title': 'R',
      'required': true,
      'comment_required': true,
      'file_required': true,
      'image_required': true,
    });

    test('evidenceOf: usullar bo\'lmasa izoh va fayl ochiq', () {
      final e = evidenceOf(ChecklistItem.fromJson({'id': 'x', 'title': 'X'}));
      expect(e.comment, isTrue);
      expect(e.file, isTrue);
      expect(e.image, isFalse);
      final m = evidenceOf(
        ChecklistItem.fromJson({
          'id': 'y',
          'title': 'Y',
          'verification_methods': ['image'],
        }),
      );
      expect(m.comment, isFalse);
      expect(m.image, isTrue);
      expect(m.file, isFalse);
    });

    test('itemProblems: bajarildi va o\'tkazish', () {
      expect(itemProblems(required, status: ChecklistStatus.done, comment: '', files: 0, images: 0), [
        ItemProblem.comment,
        ItemProblem.image,
        ItemProblem.file,
      ]);
      expect(itemProblems(required, status: ChecklistStatus.skipped, comment: ' ', files: 0, images: 0), [
        ItemProblem.reason,
        ItemProblem.skip,
      ]);
      expect(itemProblems(required, status: ChecklistStatus.done, comment: 'ok', files: 1, images: 1), isEmpty);
    });

    test('checklistBlockers va skippable', () {
      final c = OrderChecklist.fromJson({
        'items': [
          {'id': 'a', 'title': 'A', 'required': true},
          {'id': 'b', 'title': 'B', 'required': true, 'status': 'skipped'},
          {'id': 'c', 'title': 'C', 'required': true, 'status': 'skipped', 'skip_allowed': true},
          {'id': 'd', 'title': 'D'},
        ],
      });
      expect(checklistBlockers(c).map((i) => i.id), ['a', 'b']);
      expect(checklistBlockers(null), isEmpty);
      expect(skippable(c.items[1]), isTrue);
      expect(skippable(c.items[0]), isFalse);
    });
  });
}
