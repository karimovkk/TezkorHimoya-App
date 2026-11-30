import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/quality_complaint.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';

/// Faqat `mine()` uchun soxta API.
class _FakeApi implements UrgentApi {
  _FakeApi(this.mineResult);

  final Object? Function() mineResult;

  @override
  Future<dynamic> mine() async => mineResult();

  @override
  Future<dynamic> catalog() => throw UnimplementedError();
  @override
  Future<dynamic> request(String id) => throw UnimplementedError();
  @override
  Future<dynamic> cancel(String id, String reason) => throw UnimplementedError();
  @override
  Future<dynamic> rate(String id, Map<String, dynamic> body) => throw UnimplementedError();
  @override
  Future<dynamic> joinToken(String roomId, String callId) => throw UnimplementedError();
  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) => throw UnimplementedError();
}

void main() {
  group('error helpers', () {
    test('409 rating window closed: code, plain text or unrelated code', () {
      final closed = ApiError.fromResponse(409, {
        'detail': {'code': 'rating_window_closed', 'reason': 'expired', 'deadline_at': '2026-09-28T09:06:14Z'},
      });
      expect(UrgentRepository.isRatingClosed(closed), isTrue);
      expect(UrgentRepository.ratingClosedReason(closed), 'expired');

      final text = ApiError.fromResponse(409, {'detail': 'Bu ish baholangan'});
      expect(UrgentRepository.isRatingClosed(text), isTrue);

      final other = ApiError.fromResponse(409, {
        'detail': {'code': 'request_locked'},
      });
      expect(UrgentRepository.isRatingClosed(other), isFalse);
      expect(UrgentRepository.isRatingClosed(ApiError.fromResponse(422, {})), isFalse);
    });

    test('QualityComplaint.fromJson', () {
      expect(QualityComplaint.fromJson(null), isNull);
      expect(QualityComplaint.fromJson({'status': 'new'}), isNull);
      final qc = QualityComplaint.fromJson({
        'id': 'qc1',
        'work_id': 'QC-20260929-1',
        'status_label': 'Yangi',
        'detail_url': '/x',
      })!;
      expect(qc.type, 'quality_complaint');
      expect(qc.status, 'new');
      expect(qc.workId, 'QC-20260929-1');
      expect(qc.statusLabel, 'Yangi');
    });
  });

  group('attachment paths', () {
    test('relative and same-origin URLs go through ApiClient; foreign hosts do not', () {
      const base = 'https://lexgo.api.cognilabs.org';
      expect(UrgentRepository.backendPathOf('/files/a.pdf', apiBase: base)?.path, '/files/a.pdf');
      expect(UrgentRepository.backendPathOf('files/a.pdf', apiBase: base)?.path, '/files/a.pdf');
      final same = UrgentRepository.backendPathOf('https://lexgo.api.cognilabs.org/files/a.pdf?sig=1', apiBase: base)!;
      expect(same.path, '/files/a.pdf');
      expect(same.query, {'sig': '1'});
      expect(UrgentRepository.backendPathOf('https://evil.example.com/a.pdf', apiBase: base), isNull);
      expect(UrgentRepository.backendPathOf('http://lexgo.api.cognilabs.org/a.pdf', apiBase: base), isNull);
      expect(UrgentRepository.backendPathOf('  ', apiBase: base), isNull);
    });
  });

  group('meetingSession', () {
    test('join-token creds → participant session (audio when call_channel is audio)', () {
      final r = UrgentRequest.fromJson({
        'id': 'r1',
        'status': 'meeting_active',
        'payload': {'secure_chat_room_id': 'room-1', 'meeting_call_id': 'call-1', 'call_channel': 'audio'},
      });
      final s = UrgentRepository.meetingSession(
        {
          'livekit_url': 'wss://lk.example/livekit',
          'url': 'wss://other',
          'livekit_token': 'tok',
          'livekit_room': 'lkr',
        },
        r,
        title: 'Meeting',
      );
      expect(s.url, 'wss://lk.example/livekit');
      expect(s.token, 'tok');
      expect(s.room, 'lkr');
      expect(s.sessionId, 'call-1');
      expect(s.roomId, 'room-1');
      expect(s.callType, 'audio');
      expect(s.isCaller, isFalse);

      final video = UrgentRequest.fromJson({
        'id': 'r2',
        'payload': {'room_id': 'room-2', 'call_id': 'call-2'},
      });
      final v = UrgentRepository.meetingSession({'url': 'wss://lk', 'token': 't', 'room': 'x'}, video);
      expect(v.callType, 'video');
      expect(v.url, 'wss://lk');
      expect(v.isCaller, isFalse);
    });

    test('the client rejoins its own express/YTX call as the caller (hang-up ends it)', () {
      final express = UrgentRequest.fromJson({
        'id': 'r3',
        'status': 'meeting_active',
        'payload': {
          'secure_chat_room_id': 'room-3',
          'call_id': 'call-3',
          'call_status': 'active',
          'call_channel': 'audio',
          'assignment_mode': 'direct_on_duty_call',
          'immediate_call': true,
        },
      });
      final s = UrgentRepository.meetingSession({'livekit_url': 'wss://lk', 'livekit_token': 't'}, express);
      expect(s.sessionId, 'call-3');
      expect(s.roomId, 'room-3');
      expect(s.callType, 'audio');
      expect(s.isCaller, isTrue);
    });
  });

  group('mine()', () {
    test('bare list, items or requests keys', () async {
      final repo = UrgentRepository(
        _FakeApi(
          () => {
            'requests': [
              {'id': 'a'},
              {'id': 'b'},
            ],
          },
        ),
      );
      expect((await repo.mine()).map((r) => r.id), ['a', 'b']);
      final bare = UrgentRepository(
        _FakeApi(
          () => [
            {'id': 'c'},
          ],
        ),
      );
      expect((await bare.mine()).single.id, 'c');
    });

    test('a module the backend has not enabled reads as an empty list', () async {
      for (final status in [404, 405, 501]) {
        final repo = UrgentRepository(_FakeApi(() => throw ApiError(status)));
        expect(await repo.mine(), isEmpty);
      }
      final broken = UrgentRepository(_FakeApi(() => throw ApiError(500)));
      expect(broken.mine(), throwsA(isA<ApiError>()));
    });
  });

  test('realtime events that refresh the list', () {
    expect(MyUrgentRequestsController.isUrgentEvent('urgent_advokat.meeting_created'), isTrue);
    expect(MyUrgentRequestsController.isUrgentEvent('support.assist_urgent_advokat_request_created'), isTrue);
    expect(MyUrgentRequestsController.isUrgentEvent('notification.created'), isFalse);
  });
}
