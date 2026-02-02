/// Domain model for a HabitLog
/// Represents a completion record for a habit on a specific day
/// Uses normalized date format (yyyy-MM-dd) for consistent daily tracking
class HabitLog {
  final String id;
  final String habitId;
  final String date; // Normalized format: yyyy-MM-dd
  final double? value; // For quantitative habits (e.g., 5.0 for 5 times)
  final DateTime createdAt;

  const HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    this.value,
    required this.createdAt,
  });

  /// Creates a copy of this log with updated fields
  HabitLog copyWith({
    String? id,
    String? habitId,
    String? date,
    double? value,
    DateTime? createdAt,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      value: value ?? this.value,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HabitLog &&
        other.id == id &&
        other.habitId == habitId &&
        other.date == date;
  }

  @override
  int get hashCode => Object.hash(id, habitId, date);
}
