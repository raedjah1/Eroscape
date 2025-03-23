import 'dart:io';
import 'package:ffmpeg_kit_flutter_full/ffmpeg_kit.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<File?> getPictureFromGallery() async {
  try {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null) {
      return cropPicture(image.path);
    }
  } catch (e) {
    showToast("Failed to pick image: $e");
  }
  return null;
}

Future<File?> getThumbnailFromGallery() async {
  try {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null) {
      return cropThumbnail(image.path);
    }
  } catch (e) {
    showToast("Failed to pick image: $e");
  }
  return null;
}

Future<File?> getVideoFromGallery() async {
  try {
    final video = await ImagePicker().pickVideo(source: ImageSource.gallery);
    return video != null ? File(video.path) : null;
  } catch (e) {
    showToast("Failed to pick video: $e");
  }
  return null;
}

Future<File?> cropPicture(String filePath) async {
  try {
    final croppedImage = await ImageCropper().cropImage(
      sourcePath: filePath,
      maxHeight: 200,
      maxWidth: 200,
    );
    return croppedImage != null ? File(croppedImage.path) : null;
  } catch (e) {
    showToast("Failed to crop image: $e");
  }
  return null;
}

Future<File?> cropThumbnail(String filePath) async {
  try {
    final croppedImage = await ImageCropper().cropImage(
      sourcePath: filePath,
      maxHeight: 317,
      maxWidth: 381,
    );
    return croppedImage != null ? File(croppedImage.path) : null;
  } catch (e) {
    showToast("Failed to crop image: $e");
  }
  return null;
}

Future<File?> trimVideo(File videoFile, double startTime, double duration) async {
  try {
    final directory = await getTemporaryDirectory();
    final outputPath = '${directory.path}/trimmed_video.mp4';

    final startTimeString = startTime.toStringAsFixed(2);
    final durationString = duration.toStringAsFixed(2);

    final command = '-i ${videoFile.path} -ss $startTimeString -t $durationString -c copy $outputPath';
    await FFmpegKit.execute(command);

    return File(outputPath);
  } catch (e) {
    showToast("Failed to trim video: $e");
  }
  return null;
}

void showToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: Colors.black,
    textColor: Colors.white,
    fontSize: 16.0,
  );
}
