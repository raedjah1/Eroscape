// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'story_node.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class StoryNodeAdapter extends TypeAdapter<StoryNode> {
  @override
  final int typeId = 2;

  @override
  StoryNode read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StoryNode(
      id: fields[0] as String,
      options: (fields[1] as List).cast<StoryOption>(),
      isLocalVideo: fields[2] as bool,
      question: fields[3] as String,
      pk: fields[4] as int?,
      videoUrl: fields[5] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, StoryNode obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.options)
      ..writeByte(2)
      ..write(obj.isLocalVideo)
      ..writeByte(3)
      ..write(obj.question)
      ..writeByte(4)
      ..write(obj.pk)
      ..writeByte(5)
      ..write(obj.videoUrl);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoryNodeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
