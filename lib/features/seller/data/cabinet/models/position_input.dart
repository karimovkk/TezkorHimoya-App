/// Formadagi lavozim. Sanalar `YYYY-MM-DD`.
class PositionInput {
  const PositionInput({
    this.title = '',
    this.startedOn = '',
    this.endedOn = '',
    this.isCurrent = true,
    this.description = '',
  });

  final String title;
  final String startedOn;
  final String endedOn;
  final bool isCurrent;
  final String description;

  PositionInput copyWith({String? title, String? startedOn, String? endedOn, bool? isCurrent, String? description}) =>
      PositionInput(
        title: title ?? this.title,
        startedOn: startedOn ?? this.startedOn,
        endedOn: endedOn ?? this.endedOn,
        isCurrent: isCurrent ?? this.isCurrent,
        description: description ?? this.description,
      );

  static String? _isoDay(String day) => day.isEmpty ? null : '${day}T00:00:00Z';

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'started_at': _isoDay(startedOn),
        'ended_at': isCurrent ? null : _isoDay(endedOn),
        'is_current': isCurrent,
        'description': description.trim(),
      };
}
