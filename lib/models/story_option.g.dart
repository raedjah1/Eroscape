// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'story_option.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class StoryOptionAdapter extends TypeAdapter<StoryOption> {
  @override
  final int typeId = 3;

  @override
  StoryOption read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StoryOption(
      text: fields[0] as String,
      videoUrl: fields[1] as String,
      isLocalVideo: fields[2] as bool,
      nextNodeId: fields[3] as String?,
      pk: fields[4] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, StoryOption obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.text)
      ..writeByte(1)
      ..write(obj.videoUrl)
      ..writeByte(2)
      ..write(obj.isLocalVideo)
      ..writeByte(3)
      ..write(obj.nextNodeId)
      ..writeByte(4)
      ..write(obj.pk);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoryOptionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
