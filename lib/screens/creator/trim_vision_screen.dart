// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:video_trimmer/video_trimmer.dart';
// import 'package:path/path.dart' as path;

// class CreatorTrimVisionScreen extends StatefulWidget {
//   final File videoFile;

//   const CreatorTrimVisionScreen({Key? key, required this.videoFile}) : super(key: key);

//   @override
//   _CreatorTrimVisionScreenState createState() => _CreatorTrimVisionScreenState();
// }

// class _CreatorTrimVisionScreenState extends State<CreatorTrimVisionScreen> {
//   final Trimmer _trimmer = Trimmer();
//   double _startValue = 0.0;
//   double _endValue = 0.0;
//   bool _isPlaying = false;
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _loadVideo();
//   }

//   Future<void> _loadVideo() async {
//     await _trimmer.loadVideo(videoFile: widget.videoFile);
//     setState(() {
//       _isLoading = false;
//     });
//   }

//   Future<void> _saveVideo() async {
//     setState(() {
//       _isLoading = true;
//     });

//     final String outputPath = path.join(
//       path.dirname(widget.videoFile.path),
//       'trimmed_${path.basename(widget.videoFile.path)}',
//     );

//     await _trimmer.saveTrimmedVideo(
//       startValue: _startValue,
//       endValue: _endValue,
//       onSave: (String? outputPath) {
//         setState(() {
//           _isLoading = false;
//         });
//         if (outputPath != null) {
//           Navigator.pop(context, outputPath);
//         } else {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Failed to trim video')),
//           );
//         }
//       },
//       outputFormat: FileFormat.mp4,
//       videoFolderName: outputPath,
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Trim Vision"),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.check),
//             onPressed: _isLoading ? null : _saveVideo,
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : Column(
//               children: [
//                 Expanded(
//                   child: VideoViewer(trimmer: _trimmer),
//                 ),
//                 TrimViewer(
//                   trimmer: _trimmer,
//                   viewerHeight: 50.0,
//                   viewerWidth: MediaQuery.of(context).size.width,
//                   maxVideoLength: const Duration(seconds: 10),
//                   onChangeStart: (value) => _startValue = value,
//                   onChangeEnd: (value) => _endValue = value,
//                   onChangePlaybackState: (value) =>
//                       setState(() => _isPlaying = value),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.symmetric(vertical: 16.0),
//                   child: _buildPlayPauseButton(),
//                 ),
//               ],
//             ),
//     );
//   }

//   Widget _buildPlayPauseButton() {
//     return FloatingActionButton(
//       onPressed: () async {
//         bool playbackState = await _trimmer.videoPlaybackControl(
//           startValue: _startValue,
//           endValue: _endValue,
//         );
//         setState(() => _isPlaying = playbackState);
//       },
//       child: Icon(
//         _isPlaying ? Icons.pause : Icons.play_arrow,
//         size: 32.0,
//       ),
//     );
//   }
// }