import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Taklif etilgan odamning javobi (iOS "Invitees": kutilmoqda, qabul qildi,
/// rad etdi, balki).
enum AttendeeStatus { pending, accepted, declined, tentative }

/// Kim: ish mijozi (platforma foydalanuvchisi), hamkasb yoki boshqa.
enum AttendeeRole { client, colleague, other }

/// Voqeaga taklif etilgan odam (`attendees[]`; backend hali qo'llamaydi —
/// [CalendarCaps.attendees]). Kontakt qoidasi: mijoz faqat platformadagi
/// identifikatori ([userId], ishdan) bilan, hamkasb — ism va e-pochta bilan;
/// telefon raqami so'ralmaydi.
class CalendarAttendee {
  const CalendarAttendee({
    this.userId = '',
    this.name = '',
    this.email = '',
    this.role = AttendeeRole.other,
    this.status = AttendeeStatus.pending,
  });

  final String userId;
  final String name;
  final String email;
  final AttendeeRole role;
  final AttendeeStatus status;

  /// Ro'yxatdagi kalit (takrorlanmasin).
  String get key => userId.isNotEmpty ? 'u:$userId' : 'e:${email.toLowerCase()}';

  static AttendeeStatus statusOf(String raw) => switch (raw.trim().toLowerCase()) {
    'accepted' || 'accept' || 'yes' || 'going' => AttendeeStatus.accepted,
    'declined' || 'decline' || 'no' || 'rejected' => AttendeeStatus.declined,
    'tentative' || 'maybe' => AttendeeStatus.tentative,
    _ => AttendeeStatus.pending,
  };

  static AttendeeRole roleOf(String raw) => switch (raw.trim().toLowerCase()) {
    'client' || 'customer' => AttendeeRole.client,
    'colleague' || 'lawyer' || 'advocate' || 'staff' || 'member' => AttendeeRole.colleague,
    _ => AttendeeRole.other,
  };

  factory CalendarAttendee.fromJson(Map<String, dynamic> j) {
    final user = dict(j['user']);
    return CalendarAttendee(
      userId: str(pick(j, const ['user_id', 'userId']) ?? user['id']).trim(),
      name: str(pick(j, const ['name', 'full_name', 'display_name']) ?? pick(user, const ['name', 'full_name'])).trim(),
      email: str(pick(j, const ['email'])).trim(),
      role: roleOf(str(pick(j, const ['role', 'kind', 'type']))),
      status: statusOf(str(pick(j, const ['status', 'rsvp', 'response', 'response_status', 'partstat']))),
    );
  }

  /// So'rov tanasi (javob holati yuborilmaydi — uni taklif etilgan odam beradi).
  Map<String, dynamic> toJson() => {
    if (userId.isNotEmpty) 'user_id': userId,
    if (name.isNotEmpty) 'name': name,
    if (email.isNotEmpty) 'email': email,
    'role': role.name,
  };

  CalendarAttendee copyWith({AttendeeStatus? status}) =>
      CalendarAttendee(userId: userId, name: name, email: email, role: role, status: status ?? this.status);
}
