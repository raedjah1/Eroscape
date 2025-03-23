//The VisionsBlock widget is designed to display a block containing a video vision. It includes elements like the video title, views, creation time, creator's profile picture, and subscriber count. It also handles the display of
// live indicators and allows navigation to different screens based on whether the video is live or recorded.
/// The main widget for displaying a vision block.
/// This widget combines smaller sub-widgets to display a video vision.
/// It includes the background container, thumbnail, and live indicator,
/// and handles navigation to the video screen.
/// The main widget for displaying a vision block.
/// This widget combines smaller sub-widgets to display a video vision.
/// It includes the background container, thumbnail, and live indicator,
/// and handles navigation to the video screen.
//
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:video_player/video_player.dart';
// import 'package:pov/models/visions.dart';
// import 'package:pov/screens/VideoScreen.dart';
// import 'package:pov/screens/previewVideoScreen.dart';
// import 'package:pov/services/api/vision_service.dart';
// import 'package:pov/widgets/box/BackgroundContainer.dart';
// import 'package:pov/widgets/profile//Thumbnail.dart';
// import 'package:pov/widgets/detector/LiveIndicator.dart';
//
// class VisionsBlock extends StatelessWidget {
//   final double height;
//   final double width;
//   final double imgHeight;
//   final Vision vision;
//   final Function? modal;
//   final bool preview;
//   final File? file;
//
//   const VisionsBlock({
//     required this.height,
//     required this.width,
//     required this.imgHeight,
//     required this.vision,
//     this.modal,
//     this.preview = false,
//     this.file,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: () => _navigateToVideoScreen(context),
//       child: Stack(
//         fit: StackFit.loose,
//         alignment: Alignment.topCenter,
//         children: [
//           BackgroundContainer(
//             height: height,
//             width: width,
//             vision: vision,
//             modal: modal,
//             preview: preview,
//           ),
//           Thumbnail(
//             imgHeight: imgHeight,
//             width: width,
//             vision: vision,
//           ),
//           LiveIndicator(
//             width: width,
//             vision: vision,
//             preview: preview,
//           ),
//         ],
//       ),
//     );
//   }
//
//   void _navigateToVideoScreen(BuildContext context) {
//     final videoPlayerController = preview
//         ? VideoPlayerController.file(file!)
//         : VideoPlayerController.network(vision.url);
//
//     final screen = preview
//         ? PreviewVideoScreen(
//       videoPlayerController: videoPlayerController,
//       vision: vision,
//       file: file!,
//     )
//         : VideoScreen(
//       videoPlayerController: videoPlayerController,
//       vision: vision,
//     );
//
//     Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
//   }
// }
