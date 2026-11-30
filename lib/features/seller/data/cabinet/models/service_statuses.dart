/// Xizmat holati: `active` | `paused` | `inactive`.
abstract final class ServiceStatuses {
  static const active = 'active';
  static const paused = 'paused';
  static const inactive = 'inactive';
  static const all = [active, paused, inactive];
}
