import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:tezkor_himoya_app/features/scanner/id_photo/data/id_photo_spec.dart';

/// Suratdan kesib olinadigan qism (manba piksellarida): markaz ([cx], [cy])
/// va balandlik [height]; eni — o'lcham nisbatida ([widthFor]). Qism rasm
/// chetidan chiqishi mumkin — u joy fon rangi bilan to'ladi.
class IdPhotoFrame {
  const IdPhotoFrame({required this.cx, required this.cy, required this.height});

  final double cx;
  final double cy;
  final double height;

  double widthFor(IdPhotoSize size) => height * size.aspect;

  /// Kesiladigan to'rtburchak (manba piksellarida).
  Rect rectFor(IdPhotoSize size) {
    final w = widthFor(size);
    return Rect.fromLTWH(cx - w / 2, cy - height / 2, w, height);
  }

  IdPhotoFrame copyWith({double? cx, double? cy, double? height}) =>
      IdPhotoFrame(cx: cx ?? this.cx, cy: cy ?? this.cy, height: height ?? this.height);

  @override
  bool operator ==(Object other) => other is IdPhotoFrame && other.cx == cx && other.cy == cy && other.height == height;

  @override
  int get hashCode => Object.hash(cx, cy, height);

  @override
  String toString() => 'IdPhotoFrame($cx, $cy, $height)';
}

/// Kesish hisoblari: yuzga qarab o'zi joylash ("Avto"), surish va
/// kattalashtirish chegaralari.
abstract final class IdPhotoFit {
  /// Yuz qutisi (Vision: qosh ustidan iyakkacha) boshning shuncha qismi —
  /// bosh tepasi (soch) qutidan yuqorida.
  static const faceToHead = 1 / 0.7;

  /// Kesish balandligi chegarasi: eng kichigi (piksel) va rasm uzun tomoniga nisbatan eng kattasi.
  static const minHeightPx = 48.0;
  static const maxHeightScale = 3.0;

  /// Yuz qutisi ([face], manba piksellarida) bo'yicha joylash: bosh [IdPhotoSize.headRatio]
  /// ulushda, tepasida [IdPhotoSize.topRatio] bo'sh joy, yuz eni bo'yicha o'rtada. Yuz
  /// topilmasa — [centered].
  static IdPhotoFrame auto(IdPhotoSize size, {required int width, required int height, Rect? face}) {
    if (face == null || face.isEmpty || !face.isFinite) return centered(size, width: width, height: height);
    final head = face.height * faceToHead;
    final crown = face.bottom - head;
    final h = head / size.headRatio;
    final top = crown - size.topRatio * h;
    return clamp(
      IdPhotoFrame(cx: face.center.dx, cy: top + h / 2, height: h),
      width: width,
      height: height,
    );
  }

  /// Yuz topilmaganda: rasmga sig'adigan eng katta qism, markazi biroz tepada
  /// (odatda bosh suratning yuqori yarmida).
  static IdPhotoFrame centered(IdPhotoSize size, {required int width, required int height}) {
    final h = math.min(height.toDouble(), width / size.aspect) * 0.96;
    return clamp(
      IdPhotoFrame(cx: width / 2, cy: height * 0.46, height: h),
      width: width,
      height: height,
    );
  }

  /// Chegaralar: balandlik [minHeightPx]…[maxHeightScale]×uzun tomon, markaz rasm ichida.
  static IdPhotoFrame clamp(IdPhotoFrame f, {required int width, required int height}) {
    final long = math.max(width, height).toDouble();
    final h = f.height.isFinite
        ? f.height.clamp(minHeightPx, math.max(minHeightPx, long * maxHeightScale)).toDouble()
        : long;
    final cx = f.cx.isFinite ? f.cx.clamp(0.0, width.toDouble()) : width / 2;
    final cy = f.cy.isFinite ? f.cy.clamp(0.0, height.toDouble()) : height / 2;
    return IdPhotoFrame(cx: cx, cy: cy, height: h);
  }

  /// Ekrandagi ramka ([frameHeightPt] pt balandlikda) bo'yicha surish va
  /// kattalashtirish: barmoq [dx], [dy] pt siljidi va [scale] marta ochildi —
  /// rasm barmoq bilan birga yuradi (kesish markazi teskari tomonga),
  /// kattalashganda kesish balandligi kichrayadi.
  static IdPhotoFrame drag(
    IdPhotoFrame f, {
    required double dx,
    required double dy,
    double scale = 1,
    required double frameHeightPt,
    required int width,
    required int height,
  }) {
    if (frameHeightPt <= 0) return f;
    final s = scale.isFinite && scale > 0 ? scale : 1.0;
    final perPt = f.height / frameHeightPt;
    final moved = IdPhotoFrame(cx: f.cx - dx * perPt, cy: f.cy - dy * perPt, height: f.height / s);
    return clamp(moved, width: width, height: height);
  }
}
