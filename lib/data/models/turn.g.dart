// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'turn.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TurnAdapter extends TypeAdapter<Turn> {
  @override
  final int typeId = 1;

  @override
  Turn read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Turn(
      speaker: fields[0] as String,
      text: fields[1] as String,
      at: fields[2] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, Turn obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.speaker)
      ..writeByte(1)
      ..write(obj.text)
      ..writeByte(2)
      ..write(obj.at);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TurnAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
