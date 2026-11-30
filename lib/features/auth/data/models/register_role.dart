/// Ro'yxatdan o'tishda tanlanadigan rol. Backendga `client | yurist | advokat`
/// yuboriladi (`advokat_tashkiloti` ro'yxatdan o'tishda yo'q).
///
/// Web manbasi: `toBackendRole` (`law/lib/auth.tsx`).
enum RegisterRole {
  client('client'),
  lawyer('yurist'),
  advocate('advokat');

  const RegisterRole(this.wire);

  final String wire;
}
