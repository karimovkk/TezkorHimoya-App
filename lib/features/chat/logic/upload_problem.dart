enum UploadProblemKind { type, size, quota, broken }

/// Fayl yuborilmaydigan sabab (oldindan tekshiruv yoki server rad etishi).
class UploadProblem {
  const UploadProblem.type()
      : kind = UploadProblemKind.type,
        mb = 0,
        usedBytes = 0,
        quotaBytes = 0;

  const UploadProblem.size(this.mb)
      : kind = UploadProblemKind.size,
        usedBytes = 0,
        quotaBytes = 0;

  const UploadProblem.quota({required this.usedBytes, required this.quotaBytes})
      : kind = UploadProblemKind.quota,
        mb = 0;

  const UploadProblem.broken()
      : kind = UploadProblemKind.broken,
        mb = 0,
        usedBytes = 0,
        quotaBytes = 0;

  final UploadProblemKind kind;

  /// `size`: ruxsat etilgan chegara (MB).
  final int mb;

  /// `quota`: band va jami joy (bayt).
  final int usedBytes;
  final int quotaBytes;
}
