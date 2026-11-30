import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart' show sellerWebPathOf;
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_memory.dart';
import 'package:tezkor_himoya_app/core/workspace/client_folder_names.dart';

/// Mijoz papkalari yoqilganmi. Widget testlarida (`FLUTTER_TEST`) o'chiq —
/// boshqa sahifalar testlariga ortiqcha so'rov ketmasin (o'z testlari yoqadi).
final clientFolderSyncEnabledProvider = Provider<bool>((ref) => !Platform.environment.containsKey('FLUTTER_TEST'));

/// Ketma-ket chaqiruvlar (mijozlar ro'yxati, "Fayllarim", mijoz kartasi)
/// shu muddat ichida bitta yurishga yig'iladi.
final clientFolderDebounceProvider = Provider<Duration>((ref) => const Duration(milliseconds: 700));

/// Sessiyadagi ma'lum mijoz papkalari.
@immutable
class ClientFoldersState {
  const ClientFoldersState({this.rootId = '', this.folders = const {}, this.revision = 0});

  /// «Mijozlar» papkasi ('' — hali noma'lum).
  final String rootId;

  /// Mijoz ([ClientFolderTarget.key]) → papka id.
  final Map<String, String> folders;

  /// Yangi papka yaratilganda oshadi — ochiq "Fayllarim" daraxtni qayta o'qiydi.
  final int revision;

  ClientFoldersState copyWith({String? rootId, Map<String, String>? folders, int? revision}) => ClientFoldersState(
    rootId: rootId ?? this.rootId,
    folders: folders ?? this.folders,
    revision: revision ?? this.revision,
  );
}

/// Yurish natijasi.
enum ClientFolderSyncStatus {
  /// Tekshirildi (yaratilgan yoki topilgan papkalar — [ClientFolderSyncResult]).
  done,

  /// Qilinadigan ish yo'q yoki ruxsat yo'q (o'chiq, tasdiqlanmagan hisob).
  skipped,

  /// Internet yoki server xatosi — keyingi safar qayta urinadi.
  offline,
}

@immutable
class ClientFolderSyncResult {
  const ClientFolderSyncResult({this.status = ClientFolderSyncStatus.done, this.created = 0, this.found = 0});

  static const skipped = ClientFolderSyncResult(status: ClientFolderSyncStatus.skipped);
  static const offline = ClientFolderSyncResult(status: ClientFolderSyncStatus.offline);

  final ClientFolderSyncStatus status;

  /// Yaratilgan papkalar soni.
  final int created;

  /// Topilgan (avvaldan bor) papkalar soni.
  final int found;
}

/// "Fayllarim"dagi mijoz papkalari (2026-11-24, egasi: "yangi buyurtma bo'lib
/// yangi mijoz tushsa, Fayllarim ichida «Mijozlar» papkasida o'sha mijoz
/// ismi va ID'si bilan papka ochilsin").
///
/// Backend buyurtma biriktirilganda papka ochmaydi (backend vazifasi), shuning
/// uchun ilova o'zi, idempotent tarzda:
///
/// - qachon: mijozlar ro'yxati yuklanganda ([sync] `clients:` bilan), "Fayllarim"
///   ildizi ochilganda (`clients:` siz — ro'yxat `GET /lawyers/me/clients`
///   dan, daraxt — ochiq sahifadan) va mijoz kartasi ochilganda;
///   [clientFolderDebounceProvider] ichidagi chaqiruvlar bitta yurish;
/// - har mijoz sessiyada bir marta tekshiriladi;
/// - topish: server bog'lagan papka → telefondagi yozuv (nomi o'zgargan
///   bo'lsa ham) → «Mijozlar» ichida nom yoki ID bo'yicha ([ClientFolderPlan]);
///   yozuvdagi papka o'chirilgan bo'lsa — qayta yaratilmaydi;
/// - yaratish: `POST /workspace/folders {name: "Mijozlar"}` (yo'q bo'lsa) va
///   `{name: "<Ism> · <ID>", parent_id}`; bir yurishda ko'pi bilan
///   [maxPerRun] ta; 409 — daraxt qayta o'qilib, topilgani olinadi; 422 —
///   faqat ID bilan bir marta urinadi; 401/403 — sessiya oxirigacha to'xtaydi;
///   internet yo'q yoki 5xx — jim, keyingi chaqiruvda davom etadi;
/// - foydalanuvchi papkalari hech qachon nomlanmaydi, ko'chirilmaydi va
///   o'chirilmaydi.
///
/// Faqat tasdiqlangan advokat/yurist va rol siyosati "Mijozlarim" hamda
/// "Fayllarim"ni yopmagan bo'lsa ishlaydi.
final clientFoldersProvider = NotifierProvider<ClientFoldersController, ClientFoldersState>(
  ClientFoldersController.new,
);

class ClientFoldersController extends Notifier<ClientFoldersState> {
  /// Bir yurishda yaratiladigan papkalar chegarasi (qolgani — keyingi safar).
  static const maxPerRun = 20;

  static const _clientsPath = '/lawyers/me/clients';
  static const _treePath = '/workspace/tree';
  static const _foldersPath = '/workspace/folders';

  /// Sessiyada tekshirib bo'lingan mijozlar.
  final _done = <String>{};

  /// Navbatdagi mijozlar (keyingi yurishda).
  final _pending = <String, ClientFolderTarget>{};

  /// Keyingi yurish mijozlar ro'yxatini o'zi o'qisin.
  var _wantList = false;

  /// Ochiq sahifa bergan daraxt (so'rov tejaladi).
  List<ClientFolderRef>? _tree;

  /// Ruxsat yo'q (401/403) — sessiya oxirigacha urinilmaydi.
  var _blocked = false;

  Timer? _timer;
  Completer<ClientFolderSyncResult>? _waiter;
  Future<void> _chain = Future<void>.value();
  String _owner = '';

  @override
  ClientFoldersState build() {
    _owner = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    _done.clear();
    _pending.clear();
    _wantList = false;
    _tree = null;
    _blocked = false;
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
      final w = _waiter;
      _waiter = null;
      if (w != null && !w.isCompleted) w.complete(ClientFolderSyncResult.skipped);
    });
    return const ClientFoldersState();
  }

  ApiClient get _api => ref.read(apiClientProvider);

  /// Ishlashi mumkinmi: yoqilgan, tasdiqlangan advokat/yurist, "Mijozlarim"
  /// va "Fayllarim" rol siyosatida ochiq.
  bool get allowed {
    if (!ref.read(clientFolderSyncEnabledProvider) || _blocked) return false;
    final s = ref.read(sessionProvider);
    final user = s.user;
    if (user == null || !s.isSeller || s.sellerLimited) return false;
    for (final page in const [Routes.sellerClients, Routes.sellerFiles]) {
      final web = sellerWebPathOf(page, user.appRole);
      if (web != null && s.policy.hidesRoute(web)) return false;
    }
    return true;
  }

  /// Mijoz papkalarini tekshiradi va yo'qlarini yaratadi (yuqoridagi qoidalar).
  /// [clients] — ma'lum mijozlar (null — ro'yxat `/lawyers/me/clients` dan);
  /// [folders] — ochiq "Fayllarim" daraxti (null — `GET /workspace/tree`).
  /// Natija — yig'ilgan yurish tugaganda.
  Future<ClientFolderSyncResult> sync({List<ClientFolderTarget>? clients, List<ClientFolderRef>? folders}) {
    if (!allowed) return Future.value(ClientFolderSyncResult.skipped);
    if (clients == null) {
      _wantList = true;
    } else {
      for (final c in clients) {
        if (c.id.isNotEmpty && !_done.contains(c.key)) _pending[c.key] = c;
      }
    }
    if (!_wantList && _pending.isEmpty) return Future.value(const ClientFolderSyncResult());
    if (folders != null) _tree = folders;
    final w = _waiter ??= Completer<ClientFolderSyncResult>();
    _timer?.cancel();
    _timer = Timer(ref.read(clientFolderDebounceProvider), _fire);
    return w.future;
  }

  /// Bitta mijozning papkasi (kartadagi "Fayllar"): ma'lum bo'lsa — darhol,
  /// aks holda kutmasdan tekshiriladi (kerak bo'lsa yaratiladi). null —
  /// hozircha yo'q (internet, ruxsat yoki foydalanuvchi o'chirgan).
  Future<String?> folderFor(ClientFolderTarget client) async {
    final known = state.folders[client.key];
    if (known != null) return known;
    if (!allowed || client.id.isEmpty) return null;
    _pending[client.key] = client;
    _done.remove(client.key);
    _timer?.cancel();
    _timer = null;
    await _fire();
    return state.folders[client.key];
  }

  Future<void> _fire() {
    _timer = null;
    final w = _waiter;
    _waiter = null;
    final run = _chain.then((_) => _run());
    _chain = run.then((_) {}, onError: (Object _) {});
    return run.then(
      (r) {
        if (w != null && !w.isCompleted) w.complete(r);
      },
      onError: (Object _) {
        if (w != null && !w.isCompleted) w.complete(ClientFolderSyncResult.offline);
      },
    );
  }

  Future<ClientFolderSyncResult> _run() async {
    final owner = _owner;
    if (owner.isEmpty || !allowed) {
      _pending.clear();
      _wantList = false;
      return ClientFolderSyncResult.skipped;
    }
    final todo = Map.of(_pending);
    _pending.clear();
    final wantList = _wantList;
    _wantList = false;
    final given = _tree;
    _tree = null;
    if (wantList) {
      try {
        for (final t in ClientFolderTarget.rowsOf(await _api.get(_clientsPath))) {
          todo.putIfAbsent(t.key, () => t);
        }
      } catch (_) {
        // Ro'yxat o'qilmadi — ma'lum mijozlar bilan davom etiladi.
      }
    }
    todo.removeWhere((k, _) => _done.contains(k));
    if (todo.isEmpty || !_same(owner)) return const ClientFolderSyncResult();

    final memory = ref.read(clientFolderMemoryProvider);
    final ownerKey = ClientFolderMemoryKeys.owner(owner);
    var record = await memory.read(ownerKey);
    var folders = given;
    if (folders == null) {
      try {
        folders = ClientFolderNames.foldersOf(await _api.get(_treePath));
      } on ApiError catch (e) {
        _stopOn(e, todo.values);
        return ClientFolderSyncResult.offline;
      } catch (_) {
        _requeue(todo.values);
        return ClientFolderSyncResult.offline;
      }
    }
    if (!_same(owner)) return ClientFolderSyncResult.skipped;

    var plan = ClientFolderPlan.of(todo.values.toList(), folders, record, hash: ClientFolderMemoryKeys.client);
    final known = <String, String>{...plan.found};
    for (final k in plan.gone) {
      _done.add(k);
    }
    for (final k in plan.found.keys) {
      _done.add(k);
    }
    var rootId = plan.rootId;
    var created = 0;
    final missing = plan.missing.take(maxPerRun).toList();
    // Chegaradan ortgani — keyingi yurishda.
    _requeue(plan.missing.skip(maxPerRun));
    var offline = false;
    var retryTree = false;
    if (missing.isNotEmpty && rootId.isEmpty) {
      try {
        rootId = ClientFolderNames.createdId(await _api.post(_foldersPath, body: {'name': ClientFolderNames.root}));
        // Javobda id yo'q — yaratilgan papka daraxtdan olinadi (ikkinchi «Mijozlar» ochilmaydi).
        if (rootId.isEmpty) retryTree = true;
      } on ApiError catch (e) {
        if (e.isConflict || e.isValidation) {
          retryTree = true;
        } else {
          _stopOn(e, missing);
          offline = true;
        }
      } catch (_) {
        _requeue(missing);
        offline = true;
      }
      if (retryTree && _same(owner)) {
        // Boshqa joyda (yoki shu payt) yaratilgan bo'lishi mumkin — daraxtdan olinadi.
        try {
          folders = ClientFolderNames.foldersOf(await _api.get(_treePath));
          plan = ClientFolderPlan.of(missing, folders, record, hash: ClientFolderMemoryKeys.client);
          rootId = plan.rootId;
          known.addAll(plan.found);
          for (final k in [...plan.found.keys, ...plan.gone]) {
            _done.add(k);
          }
          missing
            ..clear()
            ..addAll(plan.missing);
        } catch (_) {
          rootId = '';
        }
        if (rootId.isEmpty) {
          // «Mijozlar» yaratilmadi va topilmadi — bu sessiyada qayta urinilmaydi.
          for (final t in missing) {
            _done.add(t.key);
          }
          missing.clear();
        }
      }
    }
    if (!offline && rootId.isNotEmpty) {
      var conflicts = false;
      for (final t in List.of(missing)) {
        if (!_same(owner)) break;
        final id = await _create(t, rootId);
        switch (id) {
          case _Created(:final folderId):
            known[t.key] = folderId;
            _done.add(t.key);
            created++;
          case _Conflict():
            conflicts = true;
            _done.add(t.key);
          case _Rejected():
            _done.add(t.key);
          case _Stopped():
            offline = true;
            _requeue(missing.skip(missing.indexOf(t)));
        }
        if (offline) break;
      }
      if (conflicts && _same(owner)) {
        try {
          final fresh = ClientFolderNames.foldersOf(await _api.get(_treePath));
          final again = ClientFolderPlan.of(
            [
              for (final t in missing)
                if (!known.containsKey(t.key)) t,
            ],
            fresh,
            record.copyWith(rootId: rootId),
            hash: ClientFolderMemoryKeys.client,
          );
          known.addAll(again.found);
        } catch (_) {}
      }
    }
    if (!_same(owner)) return ClientFolderSyncResult.skipped;
    record = record.copyWith(
      rootId: rootId.isNotEmpty ? rootId : record.rootId,
      clients: {...record.clients, for (final e in known.entries) ClientFolderMemoryKeys.client(e.key): e.value},
    );
    await memory.write(ownerKey, record);
    if (!ref.mounted || !_same(owner)) return ClientFolderSyncResult.skipped;
    state = state.copyWith(
      rootId: rootId.isNotEmpty ? rootId : state.rootId,
      folders: {...state.folders, ...known},
      revision: created > 0 ? state.revision + 1 : state.revision,
    );
    if (offline && created == 0) return ClientFolderSyncResult.offline;
    return ClientFolderSyncResult(created: created, found: plan.found.length);
  }

  /// Bitta mijoz papkasi (`parent_id` — «Mijozlar»). 422 bo'lsa — faqat ID bilan bir marta.
  Future<_Outcome> _create(ClientFolderTarget t, String rootId) async {
    final names = [t.folderName, if (t.label.isNotEmpty && t.label != t.folderName) t.label];
    for (final name in names) {
      try {
        final id = ClientFolderNames.createdId(
          await _api.post(_foldersPath, body: {'name': name, 'parent_id': rootId}),
        );
        return id.isEmpty ? const _Rejected() : _Created(id);
      } on ApiError catch (e) {
        if (e.isConflict) return const _Conflict();
        if (e.isValidation) continue;
        if (e.isUnauthorized || e.isForbidden) _blocked = true;
        return const _Stopped();
      } catch (_) {
        return const _Stopped();
      }
    }
    return const _Rejected();
  }

  bool _same(String owner) => ref.mounted && owner == _owner;

  /// Keyingi yurishda qayta urinadi.
  void _requeue(Iterable<ClientFolderTarget> targets) {
    for (final t in targets) {
      if (!_done.contains(t.key)) _pending.putIfAbsent(t.key, () => t);
    }
  }

  /// 401/403 — ruxsat yo'q (sessiya oxirigacha to'xtaydi); qolgani — qayta urinadi.
  void _stopOn(ApiError e, Iterable<ClientFolderTarget> targets) {
    if (e.isUnauthorized || e.isForbidden) {
      _blocked = true;
      return;
    }
    _requeue(targets);
  }
}

sealed class _Outcome {
  const _Outcome();
}

class _Created extends _Outcome {
  const _Created(this.folderId);

  final String folderId;
}

/// 409 — shu nomli papka allaqachon bor (daraxtdan olinadi).
class _Conflict extends _Outcome {
  const _Conflict();
}

/// Server nomni qabul qilmadi (422) yoki id qaytarmadi — bu sessiyada qayta urinilmaydi.
class _Rejected extends _Outcome {
  const _Rejected();
}

/// Internet yo'q, 5xx yoki ruxsat yo'q — yurish to'xtaydi.
class _Stopped extends _Outcome {
  const _Stopped();
}
