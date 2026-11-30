import 'dart:convert';

/// LiveKit ma'lumot kanalidagi yozib olish xabarlari (UTF-8 JSON, `reliable`,
/// mavzusiz). Web protokoli — `components/chat/CallRoom.tsx` (`rec`, `role`,
/// `recask`, `recans`); ilovaning o'z kengaytmasi — `th.` bilan boshlanadi
/// (web noma'lum `t` ni e'tiborsiz qoldiradi).
///
/// [encode] web'dagi `JSON.stringify` bilan bayt-bayt bir xil (kalitlar
/// tartibi). [decode] hech qachon xato tashlamaydi: noma'lum (`chat`, `guard`,
/// `extans` …) yoki buzilgan xabar → null.
sealed class RecMessage {
  const RecMessage(this.at);

  /// Yuborilgan vaqt (epoch ms).
  final int at;

  Map<String, Object?> toJson();

  List<int> encode() => utf8.encode(jsonEncode(toJson()));

  /// `id` va `to` uzunligi chegarasi (begona katta xabarlarga qarshi).
  static const _maxField = 128;

  static RecMessage? decode(List<int> bytes) {
    if (bytes.isEmpty || bytes.length > 64 * 1024) return null;
    try {
      final v = jsonDecode(utf8.decode(bytes, allowMalformed: true));
      if (v is! Map) return null;
      final t = v['t'];
      if (t is! String) return null;
      final at = _int(v['at']);
      String text(String key) {
        final s = v[key];
        if (s is! String) return '';
        final trimmed = s.trim();
        return trimmed.length > _maxField ? '' : trimmed;
      }

      switch (t) {
        case 'rec':
          return RecOn(on: v['on'] == true, at: at);
        case 'role':
          return v['approver'] == true ? RoleAnnounce(at: at) : null;
        case 'recask':
          return RecAsk(mode: v['mode'] == 'screen' ? 'screen' : 'audio', at: at);
        case 'recans':
          return RecAnswer(to: text('to'), allowed: v['allowed'] == true, at: at);
        case 'th.recconsent':
          final id = text('id');
          return id.isEmpty ? null : ConsentAsk(id: id, mode: v['mode'] == 'screen' ? 'screen' : 'audio', at: at);
        case 'th.recconsent.seen':
          final id = text('id');
          return id.isEmpty ? null : ConsentSeen(id: id, to: text('to'), at: at);
        case 'th.recconsent.answer':
          final id = text('id');
          return id.isEmpty ? null : ConsentAnswer(id: id, to: text('to'), allowed: v['allowed'] == true, at: at);
        case 'th.recconsent.cancel':
          final id = text('id');
          return id.isEmpty ? null : ConsentCancel(id: id, at: at);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static int _int(Object? v) => v is num && v.isFinite ? v.round() : 0;
}

/// `{t:'rec', on, at}` — yuboruvchi yozishni boshladi / to'xtatdi.
final class RecOn extends RecMessage {
  const RecOn({required this.on, required int at}) : super(at);

  final bool on;

  @override
  Map<String, Object?> toJson() => {'t': 'rec', 'on': on, 'at': at};
}

/// `{t:'role', approver:true, at}` — yuboruvchi ruxsat bera oladi (advokat/yurist).
final class RoleAnnounce extends RecMessage {
  const RoleAnnounce({required int at}) : super(at);

  @override
  Map<String, Object?> toJson() => {'t': 'role', 'approver': true, 'at': at};
}

/// `{t:'recask', mode, at}` — mijoz yozib olishga ruxsat so'raydi.
final class RecAsk extends RecMessage {
  const RecAsk({this.mode = 'audio', required int at}) : super(at);

  final String mode;

  @override
  Map<String, Object?> toJson() => {'t': 'recask', 'mode': mode, 'at': at};
}

/// `{t:'recans', to, allowed, at}` — advokat javobi ([to] — so'ragan user id).
final class RecAnswer extends RecMessage {
  const RecAnswer({required this.to, required this.allowed, required int at}) : super(at);

  final String to;
  final bool allowed;

  @override
  Map<String, Object?> toJson() => {'t': 'recans', 'to': to, 'allowed': allowed, 'at': at};
}

/// `{t:'th.recconsent', id, mode, at}` — advokat har bir mijozdan rozilik so'raydi.
final class ConsentAsk extends RecMessage {
  const ConsentAsk({required this.id, this.mode = 'audio', required int at}) : super(at);

  final String id;
  final String mode;

  @override
  Map<String, Object?> toJson() => {'t': 'th.recconsent', 'id': id, 'mode': mode, 'at': at};
}

/// `{t:'th.recconsent.seen', id, to, at}` — ilovadagi mijoz so'rovni oldi
/// (3 s ichida kelmasa — mijoz veb-saytdan).
final class ConsentSeen extends RecMessage {
  const ConsentSeen({required this.id, required this.to, required int at}) : super(at);

  final String id;
  final String to;

  @override
  Map<String, Object?> toJson() => {'t': 'th.recconsent.seen', 'id': id, 'to': to, 'at': at};
}

/// `{t:'th.recconsent.answer', id, to, allowed, at}` — mijoz javobi.
final class ConsentAnswer extends RecMessage {
  const ConsentAnswer({required this.id, required this.to, required this.allowed, required int at}) : super(at);

  final String id;
  final String to;
  final bool allowed;

  @override
  Map<String, Object?> toJson() => {'t': 'th.recconsent.answer', 'id': id, 'to': to, 'allowed': allowed, 'at': at};
}

/// `{t:'th.recconsent.cancel', id, at}` — so'rov bekor (advokat qaytardi,
/// vaqt tugadi yoki kimdir rad etdi).
final class ConsentCancel extends RecMessage {
  const ConsentCancel({required this.id, required int at}) : super(at);

  final String id;

  @override
  Map<String, Object?> toJson() => {'t': 'th.recconsent.cancel', 'id': id, 'at': at};
}
