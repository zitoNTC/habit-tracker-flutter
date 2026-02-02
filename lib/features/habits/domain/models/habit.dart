/// Domain model for a Habit
/// Immutable model representing a habit to be tracked
class Habit {
  final String id;
  final String name;
  final HabitType type;
  final int checkboxCount; // For boolean type: how many checkboxes (1-10)
  final String? categoryId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Habit({
    required this.id,
    required this.name,
    required this.type,
    this.checkboxCount = 1,
    this.categoryId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a copy of this habit with updated fields
  Habit copyWith({
    String? id,
    String? name,
    HabitType? type,
    int? checkboxCount,
    String? categoryId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      checkboxCount: checkboxCount ?? this.checkboxCount,
      categoryId: categoryId ?? this.categoryId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Habit && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Type of habit tracking
enum HabitType {
  /// Boolean tracking with checkboxes
  boolean,

  /// Numeric tracking with a value input
  numeric,
}
