import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/security/biometric_authenticator.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Biometrik usul nomlari va belgisi — qurilmaga qarab (iOS: Face ID /
/// Touch ID; Android: qurilmadagi usullar bo'yicha).

/// Sozlama qatori va qulf tugmasi (ekran o'quvchi) nomi.
String bioTitle(AppLocalizations l, BioKind kind) => switch (kind) {
  BioKind.face => l.securityBioRowFace,
  BioKind.touch => l.securityBioRowTouch,
  BioKind.fingerprint => l.securityBioNameFinger,
  BioKind.faceUnlock => l.securityBioNameFaceUnlock,
  BioKind.fingerprintOrFace => l.securityBioNameBoth,
  BioKind.other || BioKind.none => l.securityBioNameOther,
};

/// Xabarlardagi nomi (`{method}`).
String bioName(AppLocalizations l, BioKind kind) => switch (kind) {
  BioKind.face => l.securityBioNameFace,
  BioKind.touch => l.securityBioNameTouch,
  _ => bioTitle(l, kind),
};

/// "… yoqish" tugmasi.
String bioEnableCta(AppLocalizations l, BioKind kind) => switch (kind) {
  BioKind.face => l.securityBioEnableFace,
  BioKind.touch => l.securityBioEnableTouch,
  _ => l.securityBioEnableOther,
};

/// Belgi: yuz — Face ID ramkasi, qolgani — barmoq izi.
IconData bioIcon(BioKind kind) => switch (kind) {
  BioKind.face || BioKind.faceUnlock => AppIcons.faceId,
  _ => AppIcons.fingerprint,
};

/// Sozlama qatori belgisi — to'ldirilgan shakl (yonidagi rasm belgilari bilan bir og'irlikda).
IconData bioIconFill(BioKind kind) => switch (kind) {
  BioKind.face || BioKind.faceUnlock => AppIcons.faceIdFill,
  _ => AppIcons.fingerprintFill,
};

/// Qulfni ochish oynasi matnlari ("PIN-kodni kiritish" — muqobil). Android
/// oynasi: sarlavha — ilova nomi, ostida usul ("Barmoq izi bilan kirish"),
/// izoh — sabab (bir matn ikki marta chiqmaydi).
BioTexts bioUnlockTexts(AppLocalizations l, BioKind kind) => BioTexts(
  reason: l.securityBioReasonUnlock,
  iosFallback: l.securityBioUsePin,
  iosCancel: l.commonCancel,
  androidTitle: l.commonAppName,
  androidHint: bioTitle(l, kind),
  androidCancel: l.securityBioUsePin,
);

/// Sozlamada yoqish oynasi matnlari (muqobil tugma yo'q).
BioTexts bioEnableTexts(AppLocalizations l, BioKind kind) => BioTexts(
  reason: l.securityBioReasonEnable,
  iosCancel: l.commonCancel,
  iosFallback: '',
  androidTitle: l.commonAppName,
  androidHint: bioTitle(l, kind),
  androidCancel: l.commonCancel,
);
