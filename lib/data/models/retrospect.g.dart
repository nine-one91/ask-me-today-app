// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'retrospect.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RetrospectAdapter extends TypeAdapter<Retrospect> {
  @override
  final int typeId = 0;

  @override
  Retrospect read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Retrospect(
      id: fields[0] as String,
      createdAt: fields[1] as DateTime,
      durationSec: fields[2] as int,
      turns: (fields[3] as List).cast<Turn>(),
      summary: fields[4] as String,
      keywords: (fields[5] as List).cast<String>(),
      mood: fields[6] as String,
      schemaVersion: fields[7] as int,
    );
  }

  @override
  void write(BinaryWriter writer, Retrospect obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.createdAt)
      ..writeByte(2)
      ..write(obj.durationSec)
      ..writeByte(3)
      ..write(obj.turns)
      ..writeByte(4)
      ..write(obj.summary)
      ..writeByte(5)
      ..write(obj.keywords)
      ..writeByte(6)
      ..write(obj.mood)
      ..writeByte(7)
      ..write(obj.schemaVersion);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RetrospectAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
