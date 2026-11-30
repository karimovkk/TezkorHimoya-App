import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_memory.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_names.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folders.dart';

import '../../../test_preview/fakes/seller_clients_fakes.dart';

// "Fayllarim"dagi mijoz papkalari: nomlar, reja va sinxronlash — takror
// yaratilmaydi, foydalanuvchi papkalariga tegilmaydi, xatolarda jim.

const _karimova = ClientFolderTarget(id: 'c1', name: 'Karimova Dilfuza', userId: 'c1', code: 'TH-418205');
const _saidova = ClientFolderTarget(
  id: '3f2a9c1e-5b7d-4e2a-9d1c-7a6b5c4d3e2f',
  name: 'Saidova Madina',
  userId: '3f2a9c1e-5b7d-4e2a-9d1c-7a6b5c4d3e2f',
);

String _hash(String key) => ClientFolderMemoryKeys.client(key);

/// "Fayllarim" va mijozlar ro'yxati — xotiradagi soxta backend.
class _Backend {
  _Backend({List<Map<String, dynamic>>? folders, List<Map<String, dynamic>>? clients})
    : folders = folders ?? [],
      clients = clients ?? [];

  final List<Map<String, dynamic>> folders;
  final List<Map<String, dynamic>> clients;
  var _n = 0;

  /// Papka yaratishga javob (null — oddiy; xato tashlashi mumkin).
  Object? Function(Map body)? onCreate;

  /// Daraxtni o'qishga javob (xato tashlashi mumkin).
  void Function()? onTree;

  ClientsFakeApi api() => ClientsFakeApi({
    'GET /workspace/tree': (_) {
      onTree?.call();
      return {'folders': folders, 'files': <Object>[], 'quota': <String, Object>{}};
    },
    'GET /lawyers/me/clients': (_) => {'items': clients},
    'POST /workspace/folders': (body) {
      final b = body! as Map;
      final custom = onCreate?.call(b);
      if (custom != null) return custom;
      _n++;
      final f = {'id': 'wf-$_n', 'name': b['name'], 'parent_id': b['parent_id'], 'status': 'active'};
      folders.add(f);
      return f;
    },
  });
}

ProviderContainer _container(
  ClientsFakeApi api, {
  MemoryClientFolderMemory? memory,
  bool enabled = true,
  SessionController Function()? session,
}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      apiClientProvider.overrideWithValue(api),
      sessionProvider.overrideWith(session ?? ClientsSellerSession.new),
      clientFolderSyncEnabledProvider.overrideWithValue(enabled),
      clientFolderDebounceProvider.overrideWithValue(Duration.zero),
      clientFolderMemoryProvider.overrideWithValue(memory ?? MemoryClientFolderMemory()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Map<String, dynamic> _folder(String id, String name, {String parent = '', String clientId = ''}) => {
  'id': id,
  'name': name,
  'parent_id': parent.isEmpty ? null : parent,
  'status': 'active',
  if (clientId.isNotEmpty) 'client_id': clientId,
};

void main() {
  group('names', () {
    test('folder name: "<name> · <ID>", short id from the first 8 letters and digits, length capped', () {
      expect(_karimova.folderName, 'Karimova Dilfuza · TH-418205');
      expect(_saidova.label, '3F2A9C1E');
      expect(_saidova.folderName, 'Saidova Madina · 3F2A9C1E');
      expect(const ClientFolderTarget(id: 'c9', name: '').folderName, 'Mijoz · C9');
      // Taqiqlangan belgilar va ortiqcha bo'shliqlar.
      expect(ClientFolderNames.folderName(' Ali / Vali\n  ', 'X1'), 'Ali Vali · X1');
      final long = ClientFolderNames.folderName('A' * 300, 'TH-1');
      expect(long.length, ClientFolderNames.maxLength);
      expect(long.endsWith(' · TH-1'), isTrue);
    });

    test('root is recognized in Latin and Cyrillic; matches by name, ID tail or long token', () {
      expect(ClientFolderNames.isRoot('Mijozlar'), isTrue);
      expect(ClientFolderNames.isRoot('  мижозлар '), isTrue);
      expect(ClientFolderNames.isRoot('Mijozlar 2'), isFalse);
      expect(ClientFolderNames.matches('Karimova Dilfuza · TH-418205', _karimova), isTrue);
      expect(ClientFolderNames.matches('Dilfuza (TH-418205)', _karimova), isTrue);
      // Server keyin lexgo_id bersa ham — eski (qisqa id li) papka tanilib turadi.
      const later = ClientFolderTarget(
        id: '3f2a9c1e-5b7d-4e2a-9d1c-7a6b5c4d3e2f',
        name: 'Saidova Madina',
        userId: '3f2a9c1e-5b7d-4e2a-9d1c-7a6b5c4d3e2f',
        code: 'TH-77',
      );
      expect(ClientFolderNames.matches('Saidova Madina · 3F2A9C1E', later), isTrue);
      expect(ClientFolderNames.matches('Karimova Dilfuza', _karimova), isFalse);
      // Qisqa id faqat oxirida ("· C1") tanladi — tasodifiy moslik yo'q.
      const short = ClientFolderTarget(id: 'c1', name: 'Ali');
      expect(ClientFolderNames.matches('Ali · C1', short), isTrue);
      expect(ClientFolderNames.matches('Ccc1 hujjatlar', short), isFalse);
    });

    test('client rows: id, user id (manual has none), lexgo id; rows without id are dropped', () {
      final rows = ClientFolderTarget.rowsOf({
        'items': [
          {'id': 'c1', 'name': 'Karimova Dilfuza 3f2a9c1e', 'lexgo_id': 'TH-1'},
          {'id': 'm1', 'name': 'Yusupov Jasur', 'type': 'manual'},
          {'name': 'No id'},
          {'id': 'c1', 'name': 'Duplicate'},
        ],
      });
      expect(rows.map((t) => t.id), ['c1', 'm1']);
      expect(rows.first.name, 'Karimova Dilfuza');
      expect(rows.first.code, 'TH-1');
      expect(rows.first.userId, 'c1');
      expect(rows.last.userId, '');
    });

    test('tree folders: deleted and id-less dropped; created id from {…} or {folder: …}', () {
      final refs = ClientFolderNames.foldersOf({
        'data': {
          'folders': [
            _folder('a', 'Mijozlar'),
            {'id': 'b', 'name': 'X', 'status': 'deleted'},
            {'name': 'no id'},
            _folder('c', 'Y', parent: 'a', clientId: 'u1'),
          ],
        },
      });
      expect(refs.map((f) => f.id), ['a', 'c']);
      expect(refs.last.clientId, 'u1');
      expect(ClientFolderNames.createdId({'id': 'x'}), 'x');
      expect(
        ClientFolderNames.createdId({
          'folder': {'id': 'y'},
        }),
        'y',
      );
      expect(ClientFolderNames.createdId(null), '');
    });
  });

  group('plan', () {
    List<ClientFolderRef> refs(List<Map<String, dynamic>> list) => ClientFolderNames.foldersOf({'folders': list});

    test('server tag, remembered folder (renamed), remembered but deleted, name under root, missing', () {
      final tree = refs([
        _folder('root', 'Mijozlar'),
        _folder('f1', 'Dilfuza opa', parent: 'root'),
        _folder('f2', 'Saidova Madina · 3F2A9C1E', parent: 'root'),
        _folder('f3', 'Server', clientId: 'u9'),
      ]);
      final record = ClientFolderRecord(rootId: 'root', clients: {_hash('c1'): 'f1', _hash('gone'): 'deleted'});
      final plan = ClientFolderPlan.of(
        [
          _karimova,
          _saidova,
          const ClientFolderTarget(id: 'x9', name: 'Tagged', userId: 'u9'),
          const ClientFolderTarget(id: 'gone', name: 'Deleted'),
          const ClientFolderTarget(id: 'new', name: 'Yangi'),
        ],
        tree,
        record,
        hash: _hash,
      );
      expect(plan.rootId, 'root');
      expect(plan.found, {'c1': 'f1', _saidova.id: 'f2', 'x9': 'f3'});
      expect(plan.gone, {'gone'});
      expect(plan.missing.map((t) => t.id), ['new']);
    });

    test('a folder named like the client outside «Mijozlar» is not taken; no root yet', () {
      final plan = ClientFolderPlan.of(
        [_karimova],
        refs([_folder('f1', 'Karimova Dilfuza · TH-418205')]),
        ClientFolderRecord.empty,
        hash: _hash,
      );
      expect(plan.rootId, '');
      expect(plan.missing, [_karimova]);
    });
  });

  group('sync', () {
    test('creates «Mijozlar» once and one folder per client; the same session does not ask again', () async {
      final b = _Backend();
      final api = b.api();
      final memory = MemoryClientFolderMemory();
      final c = _container(api, memory: memory);
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova, _saidova]);
      expect(r.created, 2);
      expect(api.calls, [
        'GET /workspace/tree',
        'POST /workspace/folders',
        'POST /workspace/folders',
        'POST /workspace/folders',
      ]);
      expect(api.bodies[1], {'name': 'Mijozlar'});
      expect(api.bodies[2], {'name': 'Karimova Dilfuza · TH-418205', 'parent_id': 'wf-1'});
      expect(api.bodies[3], {'name': 'Saidova Madina · 3F2A9C1E', 'parent_id': 'wf-1'});
      final s = c.read(clientFoldersProvider);
      expect(s.rootId, 'wf-1');
      expect(s.folders, {'c1': 'wf-2', _saidova.id: 'wf-3'});
      expect(s.revision, 1);
      final owner = memory.records.values.single;
      expect(owner.rootId, 'wf-1');
      expect(owner.clients.values.toSet(), {'wf-2', 'wf-3'});
      // Asl id'lar telefonda saqlanmaydi.
      expect(owner.clients.keys, isNot(contains('c1')));
      expect(owner.clients.keys, isNot(contains(_saidova.id)));

      api.calls.clear();
      final again = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova, _saidova]);
      expect(again.created, 0);
      expect(api.calls, isEmpty, reason: 'once per session per client');
    });

    test('next session: remembered folders (also renamed) are found; a deleted one is not made again', () async {
      final b = _Backend();
      final memory = MemoryClientFolderMemory();
      await _container(
        b.api(),
        memory: memory,
      ).read(clientFoldersProvider.notifier).sync(clients: [_karimova, _saidova]);
      // Foydalanuvchi bittasini qayta nomladi, ikkinchisini o'chirdi.
      b.folders
        ..firstWhere((f) => f['id'] == 'wf-2')['name'] = 'Dilfuza opa'
        ..removeWhere((f) => f['id'] == 'wf-3');
      final api = b.api();
      final c = _container(api, memory: memory);
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova, _saidova]);
      expect(r.created, 0);
      expect(api.calls, ['GET /workspace/tree']);
      expect(c.read(clientFoldersProvider).folders, {'c1': 'wf-2'});
      expect(b.folders.firstWhere((f) => f['id'] == 'wf-2')['name'], 'Dilfuza opa', reason: 'user folders untouched');
    });

    test('new phone (empty memory): folders under «Mijozlar» are found by name — no duplicates', () async {
      final b = _Backend(
        folders: [
          _folder('r', 'Mijozlar'),
          _folder('k', 'Karimova Dilfuza · TH-418205', parent: 'r'),
          _folder('s', 'Saidova Madina · 3F2A9C1E', parent: 'r'),
        ],
      );
      final api = b.api();
      final c = _container(api);
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova, _saidova]);
      expect(r.created, 0);
      expect(r.found, 2);
      expect(api.count('POST /workspace/folders'), 0);
      expect(c.read(clientFoldersProvider).rootId, 'r');
    });

    test('calls inside the debounce window are one run; the open tree is reused', () async {
      final b = _Backend(folders: [_folder('r', 'Mijozlar')]);
      final api = b.api();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sessionProvider.overrideWith(ClientsSellerSession.new),
          clientFolderSyncEnabledProvider.overrideWithValue(true),
          clientFolderDebounceProvider.overrideWithValue(const Duration(milliseconds: 30)),
          clientFolderMemoryProvider.overrideWithValue(MemoryClientFolderMemory()),
        ],
      );
      addTearDown(c.dispose);
      final n = c.read(clientFoldersProvider.notifier);
      final a = n.sync(clients: [_karimova]);
      final tree = ClientFolderNames.foldersOf({'folders': b.folders});
      final bb = n.sync(clients: [_saidova], folders: tree);
      final results = await Future.wait([a, bb]);
      expect(results.map((r) => r.created), [2, 2]);
      expect(api.count('GET /workspace/tree'), 0, reason: 'the tree from the open page');
      expect(api.count('POST /workspace/folders'), 2);
    });

    test('Fayllarim root: the clients list is read by the sync itself', () async {
      final b = _Backend(
        clients: [
          {'id': 'c1', 'name': 'Karimova Dilfuza', 'lexgo_id': 'TH-418205'},
          {'id': 'm1', 'name': 'Yusupov Jasur', 'type': 'manual'},
        ],
      );
      final api = b.api();
      final c = _container(api);
      final r = await c.read(clientFoldersProvider.notifier).sync(folders: const []);
      expect(r.created, 2);
      expect(api.calls.first, 'GET /lawyers/me/clients');
      expect(b.folders.map((f) => f['name']), ['Mijozlar', 'Karimova Dilfuza · TH-418205', 'Yusupov Jasur · M1']);
    });

    test('409 on a client folder: the tree is read again and the existing folder is taken', () async {
      final b = _Backend(folders: [_folder('r', 'Mijozlar')]);
      b.onCreate = (body) {
        // Boshqa telefon shu payt yaratdi.
        b.folders.add(_folder('other', body['name'] as String, parent: 'r'));
        throw ApiError(409, code: 'folder_exists');
      };
      final api = b.api();
      final c = _container(api);
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      expect(r.created, 0);
      expect(c.read(clientFoldersProvider).folders, {'c1': 'other'});
      expect(api.count('GET /workspace/tree'), 2);
    });

    test('«Mijozlar» made but the answer has no id: taken from the tree — no second root', () async {
      final b = _Backend();
      var n = 0;
      b.onCreate = (body) {
        n++;
        final f = _folder('x$n', body['name'] as String, parent: '${body['parent_id'] ?? ''}');
        b.folders.add(f);
        return body['name'] == 'Mijozlar' ? <String, Object>{} : f;
      };
      final api = b.api();
      final c = _container(api);
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      expect(r.created, 1);
      expect(b.folders.where((f) => f['name'] == 'Mijozlar'), hasLength(1));
      expect(c.read(clientFoldersProvider).rootId, 'x1');
      expect(b.folders.last['parent_id'], 'x1');
    });

    test('422 on the full name: one more try with the ID only, then given up for the session', () async {
      final b = _Backend(folders: [_folder('r', 'Mijozlar')]);
      var tries = 0;
      b.onCreate = (body) {
        tries++;
        if (body['name'] != 'TH-418205') throw ApiError(422, code: 'invalid_name');
        return null;
      };
      final c = _container(b.api());
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      expect(r.created, 1);
      expect(tries, 2);
      expect(b.folders.last['name'], 'TH-418205');

      final b2 = _Backend(folders: [_folder('r', 'Mijozlar')])..onCreate = (_) => throw ApiError(422);
      final api2 = b2.api();
      final c2 = _container(api2);
      await c2.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      expect(api2.count('POST /workspace/folders'), 2);
      api2.calls.clear();
      await c2.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      expect(api2.calls, isEmpty, reason: 'rejected names are not retried in the same session');
    });

    test('offline: nothing breaks, the client is tried again on the next call', () async {
      final b = _Backend();
      var offline = true;
      b.onTree = () {
        if (offline) throw ApiError.network();
      };
      final api = b.api();
      final c = _container(api);
      final first = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      expect(first.status, ClientFolderSyncStatus.offline);
      expect(api.count('POST /workspace/folders'), 0);
      offline = false;
      final second = await c.read(clientFoldersProvider.notifier).sync(clients: const []);
      expect(second.created, 1, reason: 'the waiting client is retried');
    });

    test('403 on create: stops for the session (no more requests)', () async {
      final b = _Backend(folders: [_folder('r', 'Mijozlar')])..onCreate = (_) => throw ApiError(403);
      final api = b.api();
      final c = _container(api);
      await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
      api.calls.clear();
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_saidova]);
      expect(r.status, ClientFolderSyncStatus.skipped);
      expect(api.calls, isEmpty);
    });

    test('at most ${ClientFoldersController.maxPerRun} folders per run; the rest on the next call', () async {
      final b = _Backend(folders: [_folder('r', 'Mijozlar')]);
      final api = b.api();
      final c = _container(api);
      final many = [for (var i = 0; i < 25; i++) ClientFolderTarget(id: 'c$i', name: 'Mijoz $i')];
      final r = await c.read(clientFoldersProvider.notifier).sync(clients: many);
      expect(r.created, ClientFoldersController.maxPerRun);
      final r2 = await c.read(clientFoldersProvider.notifier).sync(clients: const []);
      expect(r2.created, 5);
      expect(api.count('POST /workspace/folders'), 25);
    });

    test('folderFor: known — at once; unknown — checked right away (no debounce)', () async {
      final b = _Backend(
        folders: [
          _folder('r', 'Mijozlar'),
          _folder('k', 'Karimova Dilfuza · TH-418205', parent: 'r'),
        ],
      );
      final api = b.api();
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(api),
          sessionProvider.overrideWith(ClientsSellerSession.new),
          clientFolderSyncEnabledProvider.overrideWithValue(true),
          clientFolderDebounceProvider.overrideWithValue(const Duration(hours: 1)),
          clientFolderMemoryProvider.overrideWithValue(MemoryClientFolderMemory()),
        ],
      );
      addTearDown(c.dispose);
      final n = c.read(clientFoldersProvider.notifier);
      expect(await n.folderFor(_karimova), 'k');
      api.calls.clear();
      expect(await n.folderFor(_karimova), 'k');
      expect(api.calls, isEmpty);
      expect(await n.folderFor(_saidova), isNotNull);
      expect(api.count('POST /workspace/folders'), 1);
    });

    test('off, unverified or hidden by the role policy: no request at all', () async {
      for (final (enabled, session) in <(bool, SessionController Function())>[
        (false, ClientsSellerSession.new),
        (true, () => ClientsSellerSession(limited: true)),
        (true, () => _HiddenFiles()),
      ]) {
        final api = _Backend().api();
        final c = _container(api, enabled: enabled, session: session);
        final r = await c.read(clientFoldersProvider.notifier).sync(clients: [_karimova]);
        expect(r.status, ClientFolderSyncStatus.skipped);
        expect(await c.read(clientFoldersProvider.notifier).folderFor(_karimova), isNull);
        expect(api.calls, isEmpty);
      }
    });
  });
}

/// "Fayllarim" rol siyosatida yopilgan advokat.
class _HiddenFiles extends ClientsSellerSession {
  @override
  SessionState build() {
    final s = super.build();
    return s.copyWith(
      policy: const RolePolicyState(
        PolicyStatus.ready,
        RolePolicy(
          policyVersion: '1',
          roleProfile: 'advokat',
          hiddenPageIds: {},
          defaultRoute: '',
          hiddenRoutes: {'/portal/advocate/files'},
        ),
      ),
    );
  }
}
