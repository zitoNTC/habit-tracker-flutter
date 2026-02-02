import 'package:hive/hive.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';

/// Hive entity for Habit persistence
/// Maps domain Habit model to database storage
@HiveType(typeId: 0)
class HabitEntity extends HiveObject {
  @HiveField(0)
  late String habitId;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late int type; // 0 = boolean, 1 = numeric

  @HiveField(3)
  late int checkboxCount; // For boolean type: how many checkboxes (1-10)

  @HiveField(4)
  String? categoryId;

  @HiveField(5)
  late DateTime createdAt;

  @HiveField(6)
  late DateTime updatedAt;

  /// Default constructor
  HabitEntity();

  /// Converts domain Habit to entity
  factory HabitEntity.fromDomain(Habit habit) {
    return HabitEntity()
      ..habitId = habit.id
      ..name = habit.name
      ..type = habit.type == HabitType.boolean ? 0 : 1
      ..checkboxCount = habit.checkboxCount
      ..categoryId = habit.categoryId
      ..createdAt = habit.createdAt
      ..updatedAt = habit.updatedAt;
  }

  /// Converts entity to domain Habit
  Habit toDomain() {
    return Habit(
      id: habitId,
      name: name,
      type: type == 0 ? HabitType.boolean : HabitType.numeric,
      checkboxCount: checkboxCount,
      categoryId: categoryId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Hive adapter for HabitEntity
class HabitEntityAdapter extends TypeAdapter<HabitEntity> {
  @override
  final int typeId = 0;

  @override
  HabitEntity read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HabitEntity()
      ..habitId = fields[0] as String
      ..name = fields[1] as String
      ..type = fields[2] as int
      ..checkboxCount = fields[3] as int
      ..categoryId = fields[4] as String?
      ..createdAt = fields[5] as DateTime
      ..updatedAt = fields[6] as DateTime;
  }

  @override
  void write(BinaryWriter writer, HabitEntity obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.habitId)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.checkboxCount)
      ..writeByte(4)
      ..write(obj.categoryId)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitEntityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
