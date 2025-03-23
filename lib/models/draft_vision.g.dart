// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'draft_vision.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DraftVisionAdapter extends TypeAdapter<DraftVision> {
  @override
  final int typeId = 1;

  @override
  DraftVision read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DraftVision(
      title: fields[0] as String,
      description: fields[1] as String,
      thumbnailPath: fields[2] as String,
      videoPath: fields[3] as String,
      hashtags: (fields[4] as List).cast<String>(),
      isHighlight: fields[5] as bool,
      aspectRatio: fields[6] as String,
      stereoMapping: fields[7] as String,
      maxResolution: fields[8] as String,
      createdAt: fields[9] as DateTime,
      isGoogleDrive: fields[10] as bool,
      googleDriveFileId: fields[11] as String?,
      storyNodes: (fields[12] as List?)?.cast<StoryNode>(),
      accessType: fields[13] as String,
      priceCredits: fields[14] as double?,
    );
  }

  @override
  void write(BinaryWriter writer, DraftVision obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.description)
      ..writeByte(2)
      ..write(obj.thumbnailPath)
      ..writeByte(3)
      ..write(obj.videoPath)
      ..writeByte(4)
      ..write(obj.hashtags)
      ..writeByte(5)
      ..write(obj.isHighlight)
      ..writeByte(6)
      ..write(obj.aspectRatio)
      ..writeByte(7)
      ..write(obj.stereoMapping)
      ..writeByte(8)
      ..write(obj.maxResolution)
      ..writeByte(9)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.isGoogleDrive)
      ..writeByte(11)
      ..write(obj.googleDriveFileId)
      ..writeByte(12)
      ..write(obj.storyNodes)
      ..writeByte(13)
      ..write(obj.accessType)
      ..writeByte(14)
      ..write(obj.priceCredits);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DraftVisionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
