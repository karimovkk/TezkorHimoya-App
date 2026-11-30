import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/recording_files.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_store.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';

/// "Bugun" — ko'rinishlar va testlarda bir xil.
final recPreviewNow = DateTime(2026, 11, 21, 18, 30);

class RecFakeSession extends SessionController {
  RecFakeSession(this.role);

  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-rec', 'role': role, 'name': 'Salim Nazarov', 'phone': '+998901234567'}),
    policy: const RolePolicyState.off(),
  );
}

/// Diskka tegmaydigan ombor.
class MemRecordingsStore extends RecordingsStore {
  MemRecordingsStore(List<MeetingRecording> items, {this.fail = false})
    : items = List.of(items),
      super(root: () async => Directory.systemTemp);

  final List<MeetingRecording> items;
  bool fail;
  bool failDelete = false;
  bool missingAudio = false;
  final deleted = <String>[];
  int lists = 0;

  @override
  Future<List<MeetingRecording>> list(String userId, {String? activeId}) async {
    lists++;
    if (fail) throw const FileSystemException('read failed');
    return List.of(items);
  }

  @override
  Future<File?> audioOf(String userId, String id) async => missingAudio ? null : File('/fake/recordings/$id.wav');

  @override
  Future<void> delete(String userId, String id) async {
    if (failDelete) throw const FileSystemException('delete failed');
    deleted.add(id);
    items.removeWhere((r) => r.id == id);
  }

  @override
  Future<int> totalBytes(String userId) async => items.fold<int>(0, (s, r) => s + r.sizeBytes);
}

class FakeRecordingFiles extends RecordingFiles {
  FakeRecordingFiles({this.ok = true});

  bool ok;
  final opened = <({String path, String name})>[];
  final shared = <({String path, String name})>[];

  @override
  Future<bool> open(String path, {required String name}) async {
    opened.add((path: path, name: name));
    return ok;
  }

  @override
  Future<bool> share(String path, {required String name}) async {
    shared.add((path: path, name: name));
    return ok;
  }
}

MeetingRecording recSample({
  required String id,
  required DateTime at,
  String title = '',
  int durationMs = 73000,
  RecordingStatus status = RecordingStatus.ready,
  List<String> consentBy = const [],
  List<String> notified = const [],
  RecorderRole role = RecorderRole.seller,
}) => MeetingRecording(
  id: id,
  fileName: '$id.wav',
  createdAt: at.toUtc(),
  durationMs: durationMs,
  sizeBytes: 44 + durationMs * 32,
  title: title,
  status: status,
  consentBy: consentBy,
  notified: notified,
  role: role,
);

/// Ro'yxat namunasi: bugun (rozilik bilan, veb-saytdagi mijoz bilan,
/// tiklangan), kecha (mijoz yozuvi), o'tgan hafta.
List<MeetingRecording> recSamples() => [
  recSample(
    id: '20261121-130500-a1b2',
    at: DateTime(2026, 11, 21, 18, 5),
    title: 'Aziz Karimov',
    durationMs: 1874000,
    consentBy: const ['Aziz Karimov'],
  ),
  recSample(
    id: '20261121-092000-c3d4',
    at: DateTime(2026, 11, 21, 14, 20),
    title: 'Ijara shartnomasi bo\'yicha maslahat',
    durationMs: 412000,
    notified: const ['Malika Yusupova'],
  ),
  recSample(
    id: '20261121-051000-e5f6',
    at: DateTime(2026, 11, 21, 10, 10),
    durationMs: 95000,
    status: RecordingStatus.recovered,
  ),
  recSample(
    id: '20261120-150000-0a0b',
    at: DateTime(2026, 11, 20, 20, 0),
    title: 'Advokat Salim Nazarov',
    durationMs: 5402000,
    consentBy: const ['Salim Nazarov'],
    role: RecorderRole.client,
  ),
  recSample(
    id: '20261114-080000-1c1d',
    at: DateTime(2026, 11, 14, 13, 0),
    title: 'Hujjat uchrashuvi',
    durationMs: 61000,
  ),
];

List<Override> recordingsOverrides(MemRecordingsStore store, {FakeRecordingFiles? files, String role = 'advokat'}) => [
  sessionProvider.overrideWith(() => RecFakeSession(role)),
  recordingsStoreProvider.overrideWithValue(store),
  recordingFilesProvider.overrideWithValue(files ?? FakeRecordingFiles()),
];

/// Qo'ng'iroq yozib olish holatlari (ko'rinish va joylashuv testlari uchun).
abstract final class RecStates {
  static final _expires = DateTime(2026, 11, 21, 18, 31);

  static const idleSeller = CallRecState(audience: RecAudience.sellerWithClients, canStart: true);
  static const idleClient = CallRecState(audience: RecAudience.client, canStart: true);

  static const consentingSeller = CallRecState(
    mine: RecConsenting(id: 'a1b2c3d4', waitingFor: {'c1': 'Aziz Karimov'}, left: 27),
    audience: RecAudience.sellerWithClients,
    canStart: true,
  );

  static const requestingClient = CallRecState(
    mine: RecRequesting(left: 24),
    audience: RecAudience.client,
    canStart: true,
  );

  static final consentForClient = CallRecState(
    prompts: [ConsentRequest(id: 'a1b2c3d4', identity: 's1', name: 'Salim Nazarov', expiresAt: _expires, left: 28)],
    audience: RecAudience.client,
    canStart: true,
  );

  static final askForSeller = CallRecState(
    prompts: [ApproverAsk(identity: 'c1', name: 'Aziz Karimov', expiresAt: _expires, left: 33)],
    audience: RecAudience.sellerWithClients,
    canStart: true,
  );

  static final recording = CallRecState(
    mine: RecRecording(startedAt: recPreviewNow.subtract(const Duration(minutes: 1, seconds: 23))),
    audience: RecAudience.sellerWithClients,
    canStart: true,
  );

  static const othersForClient = CallRecState(
    recBy: {'s1': 'Salim Nazarov'},
    audience: RecAudience.client,
    canStart: true,
  );

  static final both = CallRecState(
    mine: RecRecording(startedAt: recPreviewNow.subtract(const Duration(minutes: 12, seconds: 5))),
    recBy: const {'s1': 'Salim Nazarov', 'w1': 'Malika Yusupova'},
    audience: RecAudience.client,
    canStart: true,
  );

  static final done = CallRecState(
    done: RecDone(
      recording: recSample(id: 'd1', at: recPreviewNow, title: 'Aziz Karimov', durationMs: 83000),
      path: '/fake/recordings/d1.wav',
    ),
    audience: RecAudience.sellerWithClients,
    canStart: true,
  );
}
