import 'package:tezkor_himoya_app/core/config/env.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Qo'ng'iroq ishtirokchisi (`participants[]`). LiveKit `identity` = backend `user_id`.
///
/// Web: `normParticipant` (`lib/services/backend.ts`); holatlar —
/// `CallRoom.tsx` (`activeRoster`), `MeetingLauncher.tsx` (`OUT`).
class CallParticipant {
  const CallParticipant({
    required this.userId,
    required this.name,
    required this.role,
    required this.status,
    required this.micEnabled,
    required this.cameraEnabled,
    required this.screenEnabled,
    this.avatarUrl = '',
  });

  final String userId;
  final String name;

  /// Uchrashuvdagi roli (kichik harfda): `host` | `participant` | ...
  final String role;

  /// `invited` | `joined` | `left` | `declined` | `removed` | `kicked` ...
  final String status;

  /// Backend bermasa — yoqiq (web `mic_enabled !== false`).
  final bool micEnabled;
  final bool cameraEnabled;
  final bool screenEnabled;

  /// Rasm: `https://…` yoki `data:image/…` ('' — bosh harflar chiziladi).
  /// Nisbiy yo'l API manziliga ulanadi (web `absUrl`), boshqa sxema tashlanadi.
  final String avatarUrl;

  /// Tashkilotchi.
  bool get isHost => role == 'host';

  /// Qo'shilgan (xonada).
  bool get isJoined => status == 'joined';

  /// Taklif qilingan, hali javob bermagan.
  bool get isInvited => status == 'invited';

  /// Uchrashuvdan chiqarilgan yoki rad etgan — qayta kira olmaydi
  /// (web `OUT`: removed, kicked, declined).
  bool get isOut => const {'removed', 'kicked', 'declined'}.contains(status);

  /// "Ishtirokchilar · N" ro'yxatida turadi: chiqarilgan, rad etgan va
  /// chiqib ketganlar ko'rsatilmaydi (web `activeRoster`).
  bool get inRoster => !isOut && status != 'left';

  factory CallParticipant.fromJson(Map<String, dynamic> j) {
    final user = dict(j['user']);
    return CallParticipant(
      userId: str(pick(j, const ['user_id']) ?? pick(user, const ['id']) ?? j['id']).trim(),
      name: str(pick(j, const ['name']) ?? pick(user, const ['name']) ?? j['full_name']).trim(),
      role: str(j['role']).trim().toLowerCase(),
      status: str(j['status']).trim().toLowerCase(),
      micEnabled: j['mic_enabled'] != false,
      cameraEnabled: boolOf(j['camera_enabled']),
      screenEnabled: boolOf(j['screen_enabled']),
      avatarUrl: _mediaUrl(
        str(pick(j, const ['avatar_url', 'photo_url']) ?? pick(user, const ['avatar_url', 'photo_url'])),
      ),
    );
  }

  static final _scheme = RegExp(r'^[a-z][a-z0-9+.-]*:', caseSensitive: false);

  /// `https://`, `http://` va `data:image/` — o'zi; `/media/…` kabi nisbiy yo'l —
  /// [Env.apiBase] ga ulanadi; boshqa sxema (`javascript:`, `file:` …) — ''.
  static String _mediaUrl(String v) {
    final s = v.trim();
    if (s.isEmpty) return '';
    final lower = s.toLowerCase();
    if (lower.startsWith('https://') || lower.startsWith('http://') || lower.startsWith('data:image/')) return s;
    if (s.startsWith('//') || _scheme.hasMatch(s)) return '';
    final base = Env.apiBase.replaceAll(RegExp(r'/+$'), '');
    return s.startsWith('/') ? '$base$s' : '$base/$s';
  }
}
