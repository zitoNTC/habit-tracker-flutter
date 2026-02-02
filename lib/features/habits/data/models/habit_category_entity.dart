import 'package:hive/hive.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_category.dart';

/// Hive entity for habit categories
@HiveType(typeId: 2)
class HabitCategoryEntity extends HiveObject {
  @HiveField(0)
  late String categoryId;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late int colorValue;

  @HiveField(3)
  late DateTime createdAt;

  @HiveField(4)
  late DateTime updatedAt;

  HabitCategoryEntity();

  factory HabitCategoryEntity.fromDomain(HabitCategory category) {
    return HabitCategoryEntity()
      ..categoryId = category.id
      ..name = category.name
      ..colorValue = category.colorValue
      ..createdAt = category.createdAt
      ..updatedAt = category.updatedAt;
  }

  HabitCategory toDomain() {
    return HabitCategory(
      id: categoryId,
      name: name,
      colorValue: colorValue,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// Hive adapter for HabitCategoryEntity
class HabitCategoryEntityAdapter extends TypeAdapter<HabitCategoryEntity> {
  @override
  final int typeId = 2;

  @override
  HabitCategoryEntity read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HabitCategoryEntity()
      ..categoryId = fields[0] as String
      ..name = fields[1] as String
      ..colorValue = fields[2] as int
      ..createdAt = fields[3] as DateTime
      ..updatedAt = fields[4] as DateTime;
  }

  @override
  void write(BinaryWriter writer, HabitCategoryEntity obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.categoryId)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.colorValue)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitCategoryEntityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
