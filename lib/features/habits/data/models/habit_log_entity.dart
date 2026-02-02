import 'package:hive/hive.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';

/// Hive entity for HabitLog persistence
/// Maps domain HabitLog model to database storage
@HiveType(typeId: 1)
class HabitLogEntity extends HiveObject {
  @HiveField(0)
  late String logId;

  @HiveField(1)
  late String habitId;

  @HiveField(2)
  late String date; // Normalized format: yyyy-MM-dd

  @HiveField(3)
  double? value; // For quantitative habits

  @HiveField(4)
  late DateTime createdAt;

  /// Default constructor
  HabitLogEntity();

  /// Converts domain HabitLog to entity
  factory HabitLogEntity.fromDomain(HabitLog log) {
    return HabitLogEntity()
      ..logId = log.id
      ..habitId = log.habitId
      ..date = log.date
      ..value = log.value
      ..createdAt = log.createdAt;
  }

  /// Converts entity to domain HabitLog
  HabitLog toDomain() {
    return HabitLog(
      id: logId,
      habitId: habitId,
      date: date,
      value: value,
      createdAt: createdAt,
    );
  }
}

/// Hive adapter for HabitLogEntity
class HabitLogEntityAdapter extends TypeAdapter<HabitLogEntity> {
  @override
  final int typeId = 1;

  @override
  HabitLogEntity read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HabitLogEntity()
      ..logId = fields[0] as String
      ..habitId = fields[1] as String
      ..date = fields[2] as String
      ..value = fields[3] as double?
      ..createdAt = fields[4] as DateTime;
  }

  @override
  void write(BinaryWriter writer, HabitLogEntity obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.logId)
      ..writeByte(1)
      ..write(obj.habitId)
      ..writeByte(2)
      ..write(obj.date)
      ..writeByte(3)
      ..write(obj.value)
      ..writeByte(4)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitLogEntityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
