import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Katalog yo'nalishi belgisi (kalit bo'yicha; noma'lum — hujjat).
IconData docCategoryIcon(String key) => switch (key) {
  // Fuqarolik — kelishuv (qo'l siqish): `AppIcons.scales` rasmi bolg'a bo'lib chiqadi
  // (`AppGlyphs` kod nuqtasi to'qnashuvi) va jinoyatdagi bilan bir xil ko'rinardi.
  'legal-doc-civil' => AppIcons.handshake,
  'legal-doc-economic' => AppIcons.organization,
  'legal-doc-administrative' => AppIcons.bank,
  'legal-doc-criminal' => AppIcons.gavel,
  _ => AppIcons.document,
};

/// "Yuridik hujjatlarim" kartasidagi belgi: tayyorlash usuli bo'yicha.
IconData docModeIcon(String mode) => switch (mode) {
  'ai' => AppIcons.ai,
  'lawyer' => AppIcons.support,
  _ => AppIcons.editNote,
};

/// Fayl kengaytmasi (`Ijara.pdf` yoki `pdf`) → `pdf`, `docx`, ... ('' — yo'q).
String docFileExt(String nameOrFormat) {
  final s = nameOrFormat.trim().toLowerCase();
  if (s.isEmpty) return '';
  final dot = s.lastIndexOf('.');
  final ext = dot >= 0 ? s.substring(dot + 1) : s;
  return RegExp(r'^[a-z0-9]{2,5}$').hasMatch(ext) ? ext : '';
}

/// Fayl belgisi: PDF, Word yoki oddiy hujjat.
IconData docFileIcon(String ext) => switch (ext) {
  'pdf' => AppIcons.filePdf,
  'doc' || 'docx' || 'rtf' || 'odt' => AppIcons.fileDoc,
  _ => AppIcons.document,
};
