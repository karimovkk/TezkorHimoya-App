/// Virtual fon rasmlari — kod bilan chiziladi ([paintCallBackdrop]), rasm fayli yo'q.
enum CallBackdrop {
  /// Och kulrang studiya foni, chetlari biroz to'q.
  studio,

  /// Fokusdan tashqaridagi ofis derazalari (yumshoq yorug' chiziqlar va nur doiralari).
  office,

  /// Tezkor Himoya ko'ki, yumshoq yorug' doiralar.
  brand,

  /// Iliq xona devori, yuqoridan yumshoq yorug'.
  warm,
}

/// Effekt turi.
enum CallBackgroundKind { none, blurLight, blur, backdrop }

/// Uchrashuvdagi fon effekti (2026-11-28, egasi: "Google Meet'dagidek fon — xiralashtirish, virtual fon").
/// Saqlanadigan ko'rinishi — [id]: `none`, `blur_light`, `blur`, `bg:<fon>`.
class CallBackground {
  const CallBackground._(this.kind, [this.backdrop]);

  static const none = CallBackground._(CallBackgroundKind.none);
  static const blurLight = CallBackground._(CallBackgroundKind.blurLight);
  static const blur = CallBackground._(CallBackgroundKind.blur);

  factory CallBackground.image(CallBackdrop backdrop) => CallBackground._(CallBackgroundKind.backdrop, backdrop);

  final CallBackgroundKind kind;

  /// [CallBackgroundKind.backdrop] da — qaysi fon.
  final CallBackdrop? backdrop;

  bool get isNone => kind == CallBackgroundKind.none;

  /// Native kanaldagi nomi.
  String get mode => switch (kind) {
    CallBackgroundKind.none => 'none',
    CallBackgroundKind.blurLight => 'blur_light',
    CallBackgroundKind.blur => 'blur',
    CallBackgroundKind.backdrop => 'image',
  };

  String get id => kind == CallBackgroundKind.backdrop ? 'bg:${backdrop!.name}' : mode;

  /// Saqlangan [id] dan; noma'lum yoki bo'sh — [none].
  static CallBackground parse(String? id) {
    switch (id) {
      case 'blur_light':
        return blurLight;
      case 'blur':
        return blur;
    }
    if (id != null && id.startsWith('bg:')) {
      final name = id.substring(3);
      for (final b in CallBackdrop.values) {
        if (b.name == name) return CallBackground.image(b);
      }
    }
    return none;
  }

  @override
  bool operator ==(Object other) => other is CallBackground && other.kind == kind && other.backdrop == backdrop;

  @override
  int get hashCode => Object.hash(kind, backdrop);

  @override
  String toString() => 'CallBackground($id)';
}
