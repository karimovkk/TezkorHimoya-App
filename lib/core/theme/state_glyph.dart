import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/state_shape.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

/// Holat belgisi ([StateGlyphs] jadvalidagi yozuv): nima chiziladi va qanday
/// harakatlanadi.
///
/// Chiziladigani — bittasi: [asset] (bir rangli PNG, `srcIn` bilan bo'yaladi),
/// [shape] (kod bilan chiziladigan shakl) yoki [icon] (Phosphor Fill — rasm
/// ham, shakl ham bo'lmasa).
@immutable
class StateGlyph {
  const StateGlyph.asset(
    String this.asset,
    this.motion, {
    this.boost = 1,
    this.pivot,
    this.axis = 0,
    this.spin = 1,
    this.ink = full,
  }) : shape = null,
       icon = null;

  const StateGlyph.shape(
    StateShape this.shape,
    this.motion, {
    this.boost = 1,
    this.pivot,
    this.axis = 0,
    this.spin = 1,
    this.ink = full,
  }) : asset = null,
       icon = null;

  const StateGlyph.icon(
    IconData this.icon,
    this.motion, {
    this.boost = 1,
    this.pivot,
    this.axis = 0,
    this.spin = 1,
    this.ink = full,
  }) : asset = null,
       shape = null;

  /// Butun quti.
  static const full = Rect.fromLTRB(0, 0, 1, 1);

  final String? asset;
  final StateShape? shape;
  final IconData? icon;
  final StateMotion motion;

  /// Optik o'lcham: juda keng/yassi rasmlar (karta, qo'l siqish, guruh) va
  /// chetida bo'sh joyi bor "Xizmatlar" rasmlari kvadrat belgilar bilan bir
  /// xil "og'irlikda" ko'rinsin.
  final double boost;

  /// Tayanch nuqta belgi qutisida (0..1); null — harakatniki.
  final Offset? pivot;

  /// Belgining asosiy o'qi (radian): `tiltX` shu o'q atrofida (kalit o'z
  /// sterjeni atrofida buriladi).
  final double axis;

  /// Butun belgi harakatdagi burilishning qancha qismini oladi: 1 — to'liq;
  /// 0 — joyida turadi (soat: o'rniga millari yuradi); tarozi — asosida
  /// kichik tebranish (tepasidan osilgan mayatnik emas).
  final double spin;

  /// Rasmning bo'yalgan qismi belgi qutisida (0..1). Yassi rasmlar va
  /// "Xizmatlar" rasmlari ostida bo'sh joy bor — bezaklar (sakrashdagi chang)
  /// qutiga emas, belgining o'ziga tayanadi.
  final Rect ink;

  /// Burilish va kattalashish nuqtasi (0..1).
  Offset get origin => pivot ?? Offset(motion.pivotX, motion.pivotY);

  /// Bo'yalgan qism [box] (belgi qutisi) ichida.
  Rect inkIn(Rect box) => Rect.fromLTRB(
    box.left + ink.left * box.width,
    box.top + ink.top * box.height,
    box.left + ink.right * box.width,
    box.top + ink.bottom * box.height,
  );

  /// Boshqa harakat bilan (IconBadge `motion` parametri). Tayanch nuqta va
  /// burilish ulushi jadvaldagi harakatga moslangan — yangisida harakatniki.
  StateGlyph withMotion(StateMotion next) {
    if (next == motion) return this;
    if (asset != null) return StateGlyph.asset(asset!, next, boost: boost, axis: axis, ink: ink);
    if (shape != null) return StateGlyph.shape(shape!, next, boost: boost, axis: axis, ink: ink);
    return StateGlyph.icon(icon!, next, boost: boost, axis: axis, ink: ink);
  }

  @override
  bool operator ==(Object other) =>
      other is StateGlyph &&
      other.asset == asset &&
      other.shape == shape &&
      other.icon == icon &&
      other.motion == motion &&
      other.boost == boost &&
      other.pivot == pivot &&
      other.axis == axis &&
      other.spin == spin &&
      other.ink == ink;

  @override
  int get hashCode => Object.hash(asset, shape, icon, motion, boost, pivot, axis, spin, ink);

  @override
  String toString() => 'StateGlyph(${asset ?? shape ?? icon}, ${motion.name})';
}
