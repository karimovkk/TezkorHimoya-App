import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_tree.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_index.dart';
import 'package:tezkor_himoya_app/features/workspace/logic/workspace_names.dart';

import '../../../test_preview/fakes/workspace_fakes.dart';

// Tekis daraxt ustidagi hisoblar: tartib, yo'l, filtrlar, qidiruv (lotin ↔
// kirill), ko'chirish nishonlari, ichidagilar soni va nomlar.

WorkspaceIndex _index([Map<String, dynamic>? json]) =>
    WorkspaceIndex(WorkspaceTree.fromJson(json ?? wsPreviewTreeJson()));

void main() {
  test('children: folders first, then files, by name (case-insensitive)', () {
    final ix = _index();
    final root = ix.children('');
    expect(root.map((i) => i.name), [
      'Mijozlar hujjatlari',
      'Shartnomalar',
      'Sud ishlari',
      'IMG_20261121_093512.jpg',
      'Sud qarori 12-11-2026.pdf',
    ]);
    expect(ix.childCount('f-court'), 1);
    expect(ix.childCount('f-court-2026'), 3);
  });

  test('orphans (unknown parent) and self-parented folders land at the top level', () {
    final ix = _index({
      'folders': [
        wsFolderJson('a', 'A', parent: 'missing'),
        {...wsFolderJson('b', 'B'), 'parent_id': 'b'},
      ],
      'files': [wsFileJson('x', 'x.pdf', folder: 'gone')],
    });
    expect(ix.children('').map((i) => i.id), ['a', 'b', 'x']);
    expect(ix.parentOf(ix.children('').last), '');
  });

  test('path to a folder, cycle-safe', () {
    final ix = _index();
    expect(ix.pathTo('f-court-evidence').map((f) => f.id), ['f-court', 'f-court-2026', 'f-court-evidence']);
    expect(ix.pathTo(''), isEmpty);
    final cyc = _index({
      'folders': [wsFolderJson('a', 'A', parent: 'b'), wsFolderJson('b', 'B', parent: 'a')],
      'files': <Object>[],
    });
    expect(cyc.pathTo('a').length, lessThanOrEqualTo(2));
  });

  test('recent: the 10 newest files; scoped to a folder subtree', () {
    final files = [
      for (var i = 0; i < 12; i++) wsFileJson('f$i', 'fayl $i.pdf', created: '2026-11-${(10 + i)}T08:00:00Z'),
    ];
    final ix = _index({'folders': <Object>[], 'files': files});
    final recent = ix.recent('');
    expect(recent, hasLength(WorkspaceIndex.recentLimit));
    expect(recent.first.id, 'f11');
    expect(recent.every((i) => !i.isFolder), isTrue);
    final scoped = _index().recent('f-court');
    expect(scoped.map((i) => i.id).toSet(), {'d-1', 'd-2', 'd-3', 'd-4'});
  });

  test('starred: folders and files, everywhere at the top, subtree inside a folder', () {
    final ix = _index();
    expect(ix.starred('').map((i) => i.id), ['f-court', 'd-1']);
    expect(ix.starred('f-court').map((i) => i.id), ['d-1'], reason: 'the scope folder itself is not listed');
    expect(ix.starred('f-contracts'), isEmpty);
  });

  test('search: whole subtree, Latin query finds Cyrillic names and back', () {
    final ix = _index();
    expect(ix.search('', 'shartnoma').map((i) => i.id), ['f-contracts', 'd-5', 'd-3', 'd-6']);
    expect(ix.search('', 'ШАРТНОМА').map((i) => i.id), containsAll(['d-6', 'd-5']));
    expect(ix.search('f-court', 'pasport'), isEmpty, reason: 'pasport is in another folder');
    expect(ix.search('', '   '), isEmpty);
  });

  test('view combines filter and query', () {
    final ix = _index();
    expect(ix.view('', WsFilter.all, '').length, 5);
    expect(ix.view('', WsFilter.starred, 'sud').map((i) => i.id), ['f-court']);
    expect(ix.view('', WsFilter.recent, 'img').map((i) => i.id), ['d-9']);
  });

  test('move targets: not itself, not its subtree, not its current parent; top level first', () {
    final ix = _index();
    final folder = ix.children('f-court').single; // f-court-2026
    final targets = ix.moveTargets(folder);
    expect(targets.first, '', reason: 'can move up to the top level');
    expect(targets, isNot(contains('f-court')), reason: 'already there');
    expect(targets, isNot(contains('f-court-2026')));
    expect(targets, isNot(contains('f-court-evidence')), reason: 'into its own child');
    expect(targets, containsAll(['f-contracts', 'f-clients']));
    final topFile = ix.children('').last;
    expect(ix.moveTargets(topFile), isNot(contains('')), reason: 'already at the top level');
  });

  test('contents of a folder for the delete question', () {
    final ix = _index();
    expect(ix.contentsOf('f-court'), (folders: 2, files: 4));
    expect(ix.contentsOf('f-clients'), (folders: 0, files: 1));
  });

  group('names', () {
    test('clean: spaces, slashes and control characters; length limit', () {
      expect(WorkspaceNames.clean('  Sud   ishlari / 2026\n'), 'Sud ishlari 2026');
      expect(WorkspaceNames.clean('a' * 200).length, WorkspaceNames.maxLength);
    });

    test('rename keeps the extension; base selection length', () {
      expect(WorkspaceNames.withExtension('Shartnoma', 'pdf'), 'Shartnoma.pdf');
      expect(WorkspaceNames.withExtension('Shartnoma.PDF', 'pdf'), 'Shartnoma.PDF');
      expect(WorkspaceNames.withExtension('Papka', ''), 'Papka');
      expect(WorkspaceNames.baseLength('Ishonchnoma.docx', 'docx'), 'Ishonchnoma'.length);
      expect(WorkspaceNames.baseLength('README', 'md'), 6);
    });

    test('breakable: invisible break points after separators, text unchanged otherwise', () {
      final s = WorkspaceNames.breakable('IMG_20261121_093512.jpg');
      expect(s.replaceAll('​', ''), 'IMG_20261121_093512.jpg');
      expect('​'.allMatches(s).length, 3);
      expect(WorkspaceNames.breakable('Sud ishlari'), 'Sud ishlari');
    });

    test('size: units, whole numbers without .0, non-breaking space', () {
      expect(WorkspaceNames.size(0), '0 B');
      expect(WorkspaceNames.size(820), '820 B');
      expect(WorkspaceNames.size(56 * 1024), '56 KB');
      expect(WorkspaceNames.size(1900 * 1024), '1.9 MB');
      expect(WorkspaceNames.size(1024 * 1024 * 1024), '1 GB');
      // Til birliklari va o'nlik vergul (ruscha "МБ", 2026-11-23).
      const ru = ['Б', 'КБ', 'МБ', 'ГБ'];
      expect(WorkspaceNames.size(1900 * 1024, units: ru, decimal: ','), '1,9\u00A0МБ');
      expect(WorkspaceNames.size(1024 * 1024 * 1024, units: ru, decimal: ','), '1\u00A0ГБ');
      expect(WorkspaceNames.size(820, units: ru, decimal: ','), '820\u00A0Б');
    });
  });
}
