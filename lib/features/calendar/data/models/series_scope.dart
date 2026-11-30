/// Takroriy voqeani o'zgartirish yoki o'chirishda qaysi qismi (iOS: "Faqat shu
/// voqea", "Keyingi hamma voqealar", "Hamma voqealar"). Backendga
/// `scope=this|following|all` va `occurrence_start` (shu takrorning asl
/// boshlanishi, UTC) — `CalendarCaps.recurrence` yoqilganda.
enum SeriesScope {
  single('this'),
  following('following'),
  all('all');

  const SeriesScope(this.code);

  final String code;

  /// So'rov parametrlari ([occurrence] — shu takrorning asl boshlanishi).
  Map<String, String> query(DateTime? occurrence) => {
    'scope': code,
    if (occurrence != null && this != SeriesScope.all) 'occurrence_start': occurrence.toUtc().toIso8601String(),
  };
}
