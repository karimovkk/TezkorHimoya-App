/// Fayl hajmi: "820 B", "56 KB", "1.9 MB" (chatdagi `formatFileSize` bilan bir
/// xil ko'rinish — bo'limlar bir-birini import qilmaydi). 0 va manfiy — ''.
String formatDocFileSize(int bytes) {
  const kb = 1024;
  if (bytes <= 0) return '';
  if (bytes < kb) return '$bytes B';
  if (bytes < kb * kb) return '${(bytes / kb).round()} KB';
  return '${(bytes / (kb * kb)).toStringAsFixed(1)} MB';
}
