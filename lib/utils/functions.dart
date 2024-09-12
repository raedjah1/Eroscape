import 'dart:io';
import 'package:ffmpeg_kit_flutter_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_full/return_code.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Picks an image from the gallery and crops it to a square.
Future<CroppedFile?> pickAndCropImage({required double maxHeight, required double maxWidth, CropAspectRatio? aspectRatio}) async {
  try {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return null;
    return await cropImage(image.path, maxHeight: maxHeight, maxWidth: maxWidth, aspectRatio: aspectRatio);
  } catch (e) {
    showToast('Error picking image: ${e.toString()}');
    return null;
  }
}

/// Crops an image to the specified dimensions.
Future<CroppedFile?> cropImage(String filePath, {required double maxHeight, required double maxWidth, CropAspectRatio? aspectRatio}) async {
  try {
    final croppedImage = await ImageCropper().cropImage(
      sourcePath: filePath,
      maxHeight: maxHeight.toInt(),
      maxWidth: maxWidth.toInt(),
      aspectRatio: aspectRatio,
    );
    return croppedImage;
  } catch (e) {
    showToast('Error cropping image: ${e.toString()}');
    return null;
  }
}

/// Picks a video from the gallery.
Future<File?> pickVideoFromGallery() async {
  try {
    final video = await ImagePicker().pickVideo(source: ImageSource.gallery);
    return video == null ? null : File(video.path);
  } catch (e) {
    showToast('Error picking video: ${e.toString()}');
    return null;
  }
}

/// Trims a video file to the specified start time and duration.
Future<File?> trimVideo(File videoFile, double startTime, double duration, {String outputFileName = 'trimmed_video.mp4'}) async {
  try {
    final directory = await getTemporaryDirectory();
    final outputPath = '${directory.path}/$outputFileName';

    final startTimeString = startTime.toStringAsFixed(2);
    final durationString = duration.toStringAsFixed(2);

    final command = '-i ${videoFile.path} -ss $startTimeString -t $durationString -c copy $outputPath';
    final session = await FFmpegKit.execute(command);
    final returnCode = await session.getReturnCode();

    if (ReturnCode.isSuccess(returnCode)) {
      return File(outputPath);
    } else {
      showToast('Error trimming video: ${returnCode.toString()}');
      return null;
    }
  } catch (e) {
    showToast('Error trimming video: ${e.toString()}');
    return null;
  }
}

/// Displays a toast message.
void showToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    backgroundColor: Colors.black,
    textColor: Colors.white,
    fontSize: 16,
  );
}

// Usage examples:
// Future<void> exampleUsage() async {
//   final image = await pickAndCropImage(maxHeight: 200, maxWidth: 200);
//   if (image != null) {
//     showToast('Image picked and cropped: ${image.path}');
//   }

//   final video = await pickVideoFromGallery();
//   if (video != null) {
//     showToast('Video picked: ${video.path}');
//   }

//   if (video != null) {
//     final trimmedVideo = await trimVideo(video, 0, 10);
//     if (trimmedVideo != null) {
//       showToast('Video trimmed: ${trimmedVideo.path}');
//     }
//   }
// }
