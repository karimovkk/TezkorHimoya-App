/// `POST /legal/consents/{id}/accept` natijasi.
enum ConsentAcceptOutcome {
  /// Serverda bor (2xx, 409 yoki "allaqachon qabul qilingan").
  synced,

  /// Keyinroq qayta urinish kerak (tarmoq, token, limit, 5xx).
  retry,

  /// Server butunlay rad etdi (boshqa 4xx) — qayta yuborilmaydi.
  failed,
}

/// Natija va HTTP status (muvaffaqiyatda 200).
///
/// Web manbasi: `acceptLegalConsent` (`law/lib/services/backend.ts`).
class ConsentAcceptResult {
  const ConsentAcceptResult(this.outcome, this.status);

  final ConsentAcceptOutcome outcome;
  final int status;

  /// Xato statusi va matnidan natija.
  factory ConsentAcceptResult.fromError(int status, String detail) {
    if (status == 409 || RegExp('already|allaqachon|уже', caseSensitive: false).hasMatch(detail)) {
      return ConsentAcceptResult(ConsentAcceptOutcome.synced, status);
    }
    if (status == 0 || status == 401 || status == 408 || status == 425 || status == 429 || status >= 500) {
      return ConsentAcceptResult(ConsentAcceptOutcome.retry, status);
    }
    return ConsentAcceptResult(ConsentAcceptOutcome.failed, status);
  }

  /// Serverga umuman yetmagan (tarmoq yoki proxy 502): qolganlari ham xuddi
  /// shunday tugaydi, navbat to'xtatiladi.
  bool get unreachable => outcome == ConsentAcceptOutcome.retry && (status == 0 || status == 502);
}
