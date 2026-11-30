/// Buyurtmani rad etish sabablari (`reason_code`). `other` izoh talab qiladi.
///
/// Web: `DECLINE_REASONS` (`law/lib/services/backend.ts`).
abstract final class DeclineReasons {
  static const codes = [
    'capacity_or_conflict',
    'conflict_of_interest',
    'not_my_specialization',
    'busy',
    'region_far',
    'documents_insufficient',
    'prior_dispute',
    'sick_or_vacation',
    'other',
  ];

  /// Standart tanlov (web `useState("busy")`).
  static const initial = 'busy';

  /// Izoh majburiymi.
  static bool needsNote(String code) => code == 'other';
}
