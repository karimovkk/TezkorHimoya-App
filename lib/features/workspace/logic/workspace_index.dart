import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/utils/uz_translit.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_folder.dart';
import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_tree.dart';

/// Ro'yxatdagi bitta element: papka yoki fayl.
@immutable
class WsItem {
  const WsItem.folder(WorkspaceFolder this.folder) : file = null;
  const WsItem.file(WorkspaceFile this.file) : folder = null;

  final WorkspaceFolder? folder;
  final WorkspaceFile? file;

  bool get isFolder => folder != null;
  String get id => folder?.id ?? file!.id;
  String get name => folder?.name ?? file!.fileName;
  bool get starred => isFolder ? folder!.starred : file!.starred;
  DateTime? get createdAt => isFolder ? folder!.createdAt : file!.createdAt;

  /// Turi va id — papka va fayl id'si bir xil bo'lsa ham kalit takrorlanmaydi.
  String get key => isFolder ? 'folder:$id' : 'file:$id';
}

/// Filtr: hammasi (joriy papka), so'nggi 10 fayl, yulduzchalilar.
enum WsFilter { all, recent, starred }

/// Tekis daraxt ustidagi hisoblar (web `FileManager` qoidalari):
///
/// - papka ichidagilar: avval papkalar, keyin fayllar, nom bo'yicha;
/// - ota papkasi daraxtda yo'q element — eng yuqori darajada (ko'rinmay qolmasin);
/// - "So'nggilar" — eng yangi 10 fayl, "Yulduzchali" — papka va fayllar;
/// - filtr va qidiruv [scope] papkasi ichida (pastki papkalari bilan); '' — hammasi;
/// - qidiruv lotin va kirillda bir xil ishlaydi ("shartnoma" ↔ "шартнома").
class WorkspaceIndex {
  WorkspaceIndex(this.tree) {
    for (final f in tree.folders) {
      folders[f.id] = f;
    }
    for (final f in tree.folders) {
      (_folderKids[_parentOf(f)] ??= []).add(f);
    }
    for (final f in tree.files) {
      (_fileKids[folders.containsKey(f.folderId) ? f.folderId : ''] ??= []).add(f);
    }
  }

  final WorkspaceTree tree;
  final Map<String, WorkspaceFolder> folders = {};
  final Map<String, List<WorkspaceFolder>> _folderKids = {};
  final Map<String, List<WorkspaceFile>> _fileKids = {};

  /// So'nggilar ro'yxatidagi fayllar soni (web ham 10).
  static const recentLimit = 10;

  /// Papkaning otasi: daraxtda yo'q yoki o'zi bo'lsa — eng yuqori daraja.
  String _parentOf(WorkspaceFolder f) =>
      f.parentId.isNotEmpty && f.parentId != f.id && folders.containsKey(f.parentId) ? f.parentId : '';

  /// Element otasi ('' — eng yuqori daraja).
  String parentOf(WsItem item) {
    final folder = item.folder;
    if (folder != null) return _parentOf(folder);
    final id = item.file!.folderId;
    return folders.containsKey(id) ? id : '';
  }

  bool hasFolder(String id) => id.isEmpty || folders.containsKey(id);

  /// [folderId] papka ichidagilar: papkalar, keyin fayllar — nom bo'yicha.
  List<WsItem> children(String folderId) => sorted([
    for (final f in _folderKids[folderId] ?? const <WorkspaceFolder>[]) WsItem.folder(f),
    for (final f in _fileKids[folderId] ?? const <WorkspaceFile>[]) WsItem.file(f),
  ]);

  /// Papka ichidagi elementlar soni (bevosita).
  int childCount(String folderId) => (_folderKids[folderId]?.length ?? 0) + (_fileKids[folderId]?.length ?? 0);

  /// Eng yuqori darajadan [folderId] gacha papkalar (o'zi ham; '' — bo'sh).
  /// Daraxtda halqa bo'lsa ham to'xtaydi.
  List<WorkspaceFolder> pathTo(String folderId) {
    final out = <WorkspaceFolder>[];
    final seen = <String>{};
    var cur = folders[folderId];
    while (cur != null && seen.add(cur.id)) {
      out.insert(0, cur);
      final p = _parentOf(cur);
      cur = p.isEmpty ? null : folders[p];
    }
    return out;
  }

  /// [folderId] va uning hamma pastki papkalari ('' — hamma papka va '').
  Set<String> subtree(String folderId) {
    final out = <String>{folderId};
    final queue = [folderId];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      for (final k in _folderKids[id] ?? const <WorkspaceFolder>[]) {
        if (out.add(k.id)) queue.add(k.id);
      }
    }
    return out;
  }

  /// Papka ichidagi hamma narsa (pastki papkalari bilan; papkaning o'zi hisoblanmaydi).
  ({int folders, int files}) contentsOf(String folderId) {
    final ids = subtree(folderId);
    var files = 0;
    for (final id in ids) {
      files += _fileKids[id]?.length ?? 0;
    }
    return (folders: ids.length - 1, files: files);
  }

  Iterable<WsItem> _scoped(String scope) sync* {
    final ids = subtree(scope);
    for (final id in ids) {
      if (id.isNotEmpty) yield WsItem.folder(folders[id]!);
      for (final f in _fileKids[id] ?? const <WorkspaceFile>[]) {
        yield WsItem.file(f);
      }
    }
    // [scope] papkaning o'zi natijaga kirmaydi.
  }

  Iterable<WsItem> _inside(String scope) => _scoped(scope).where((i) => !(i.isFolder && i.id == scope));

  /// Eng yangi [recentLimit] fayl.
  List<WsItem> recent(String scope) {
    final files = _inside(scope).where((i) => !i.isFolder).toList()
      ..sort((a, b) {
        final at = a.createdAt, bt = b.createdAt;
        if (at == null && bt == null) return _byName(a, b);
        if (at == null) return 1;
        if (bt == null) return -1;
        final c = bt.compareTo(at);
        return c != 0 ? c : _byName(a, b);
      });
    return files.take(recentLimit).toList();
  }

  /// Yulduzchali papka va fayllar.
  List<WsItem> starred(String scope) => sorted(_inside(scope).where((i) => i.starred).toList());

  /// Nomida [query] bor papka va fayllar ('' — bo'sh ro'yxat).
  List<WsItem> search(String scope, String query) {
    final q = searchKey(query);
    if (q.isEmpty) return const [];
    return sorted(_inside(scope).where((i) => searchKey(i.name).contains(q)).toList());
  }

  /// [filter] va [query] bo'yicha [scope] dagi ro'yxat.
  List<WsItem> view(String scope, WsFilter filter, String query) {
    final base = switch (filter) {
      WsFilter.all => query.trim().isEmpty ? children(scope) : search(scope, query),
      WsFilter.recent => recent(scope),
      WsFilter.starred => starred(scope),
    };
    if (filter == WsFilter.all || query.trim().isEmpty) return base;
    final q = searchKey(query);
    return [
      for (final i in base)
        if (searchKey(i.name).contains(q)) i,
    ];
  }

  /// [item] ko'chirilishi mumkin bo'lgan papkalar: o'zi, pastki papkalari va
  /// hozirgi otasi emas. '' (eng yuqori daraja) — ro'yxat boshida, agar u
  /// allaqachon u yerda bo'lmasa.
  List<String> moveTargets(WsItem item) {
    final parent = parentOf(item);
    final banned = item.isFolder ? subtree(item.id) : <String>{};
    final out = <String>[if (parent.isNotEmpty) ''];
    final list = folders.values.where((f) => f.id != parent && !banned.contains(f.id)).toList()
      ..sort((a, b) => pathLabel(a.id).compareTo(pathLabel(b.id)));
    out.addAll(list.map((f) => f.id));
    return out;
  }

  /// Papka yo'li matni ("Sud ishlari / 2026") — saralash va qidiruv uchun.
  String pathLabel(String folderId) => pathTo(folderId).map((f) => f.name.toLowerCase()).join(' / ');

  /// Papkalar avval, keyin nom bo'yicha (katta-kichik harf farqisiz).
  static List<WsItem> sorted(List<WsItem> list) => list
    ..sort((a, b) {
      if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
      return _byName(a, b);
    });

  static int _byName(WsItem a, WsItem b) {
    final c = searchKey(a.name).compareTo(searchKey(b.name));
    return c != 0 ? c : a.id.compareTo(b.id);
  }

  /// Qidiruv kaliti: lotin yozuvida, kichik harflarda, tutuq belgilari bir xil.
  static String searchKey(String s) =>
      UzTranslit.cyrToLat(s.trim().replaceAll(RegExp('[‘’ʻʼ`´]'), "'")).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
