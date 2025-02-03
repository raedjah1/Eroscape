import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cross_file/cross_file.dart';
import 'package:video_player/video_player.dart' as standard_player;
import 'package:video_player_extra/video_player_extra.dart' as vr_player;
import 'dart:ui' as ui;
import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:ffmpeg_kit_flutter_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_full/return_code.dart';
import 'dart:math';
import 'package:flutter_svg/flutter_svg.dart' as vg;
import 'package:flutter_svg/flutter_svg.dart' as svg;

class ShareBottomSheet extends StatefulWidget {
  final VoidCallback onInstagramShare;
  final VoidCallback onTikTokShare;
  final VoidCallback onTwitterShare;
  final VoidCallback onOtherShare;
  final String videoUrl;
  final BuildContext parentContext;
  final dynamic playerController;
  final GlobalKey? playerKey;
  final String? aspectRatio;
  final String? stereoMapping;
  final dynamic vision;

  const ShareBottomSheet({
    super.key,
    required this.onInstagramShare,
    required this.onTikTokShare,
    required this.onTwitterShare,
    required this.onOtherShare,
    required this.videoUrl,
    required this.parentContext,
    this.playerController,
    this.playerKey,
    this.aspectRatio,
    this.stereoMapping,
    this.vision,
  });

  @override
  State<ShareBottomSheet> createState() => _ShareBottomSheetState();
}

class _ShareBottomSheetState extends State<ShareBottomSheet> {
  Future<String?> _captureVideoClip() async {
    try {
      debugPrint('Attempting to capture video clip...');
      debugPrint('Video format: ${widget.aspectRatio}, Stereo mapping: ${widget.stereoMapping}');
      
      if (widget.playerController == null) {
        debugPrint('No player controller provided');
        return null;
      }

      final tempDir = await getTemporaryDirectory();
      final uuid = const Uuid();
      final outputPath = path.join(tempDir.path, '${uuid.v4()}_clip.mp4');
      final tempOutputPath = path.join(tempDir.path, '${uuid.v4()}_temp.mp4');

      // Copy logo to temp directory
      final logoPath = path.join(tempDir.path, 'logo.png');
      final logoBytes = await rootBundle.load('assets/images/fox_logo.png');
      final logoFile = File(logoPath);
      await logoFile.writeAsBytes(logoBytes.buffer.asUint8List());

      // Get creator username from vision model
      final username = widget.vision?.creator?.username ?? 'povreality';
      final usernameText = '@$username';

      // Always take first 15 seconds
      final startTime = const Duration(seconds: 0);
      final endTime = const Duration(seconds: 15);

      debugPrint('Capturing first 15 seconds of video');

      // First pass: decode and extract first 15 seconds
      final extractCommand = '-i "${widget.videoUrl}" -t 15 -c copy "$tempOutputPath"';
      
      final extractSession = await FFmpegKit.execute(extractCommand);
      final extractReturnCode = await extractSession.getReturnCode();

      if (!ReturnCode.isSuccess(extractReturnCode)) {
        final logs = await extractSession.getLogs();
        debugPrint('FFmpeg clip extraction failed: ${logs.map((l) => l.getMessage()).join("\n")}');
        return null;
      }

      // Verify temp file exists
      if (!await File(tempOutputPath).exists()) {
        debugPrint('Temp file not created: $tempOutputPath');
        return null;
      }

      String filterComplex;
      
      // Now convert VR format to standard format if needed
      if (widget.aspectRatio == 'VR180' || widget.aspectRatio == 'VR360') {
        debugPrint('Converting VR video to standard format...');
        
        final isVR180 = widget.aspectRatio == 'VR180';
        
        if (widget.stereoMapping == 'normal' || widget.stereoMapping == null) {
          // For mono VR, extract front view with wider FOV
          filterComplex = isVR180
              ? '[0:v]v360=input=hequirect:output=flat:h_fov=100:v_fov=67.5:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p'
              : '[0:v]v360=input=equirect:output=flat:h_fov=90:v_fov=90:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p';
        } else if (widget.stereoMapping == 'sidebyside') {
          // For side-by-side 3D, extract left eye view with wider FOV
          filterComplex = isVR180
              ? '[0:v]crop=iw/2:ih:0:0,v360=input=hequirect:output=flat:h_fov=100:v_fov=67.5:d_fov=120:yaw=5:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p'
              : '[0:v]crop=iw/2:ih:0:0,v360=input=equirect:output=flat:h_fov=90:v_fov=90:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p';
        } else if (widget.stereoMapping == 'topbottom') {
          // For top-bottom 3D, extract top view with wider FOV
          filterComplex = isVR180
              ? '[0:v]crop=iw:ih/2:0:0,v360=input=hequirect:output=flat:h_fov=100:v_fov=67.5:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p'
              : '[0:v]crop=iw:ih/2:0:0,v360=input=equirect:output=flat:h_fov=90:v_fov=90:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p';
        } else {
          // Unknown stereo mapping, use mono with wider FOV
          filterComplex = isVR180
              ? '[0:v]v360=input=hequirect:output=flat:h_fov=100:v_fov=67.5:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p'
              : '[0:v]v360=input=equirect:output=flat:h_fov=90:v_fov=90:d_fov=120:yaw=0:pitch=0,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[base];[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];[base][watermark]overlay=W-w-50:H-h-400[v1];[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p';
        }
      } else {
        // For standard format, check if video is landscape or portrait
        debugPrint('Processing standard format video...');
        
        bool isLandscape = false;
        if (widget.playerController is standard_player.VideoPlayerController) {
          final controller = widget.playerController as standard_player.VideoPlayerController;
          final isPortrait = controller.value.size.height > controller.value.size.width;
          isLandscape = !isPortrait;
        } else if (widget.playerController is vr_player.VideoPlayerController) {
          final controller = widget.playerController as vr_player.VideoPlayerController;
          final isPortrait = controller.value.size.height > controller.value.size.width;
          isLandscape = !isPortrait;
        }
        
        debugPrint('Video orientation: ${isLandscape ? 'landscape' : 'portrait'}');
        
        if (isLandscape) {
          // For landscape videos, create centered video with blurred background
          // Using a more efficient and reliable approach:
          // 1. Split the video
          // 2. Scale down for blur (faster processing)
          // 3. Apply blur and scale back up
          // 4. Overlay original video centered
          filterComplex = '[0:v]split[original][copy];'
              '[copy]scale=160:-1,gblur=sigma=1.2,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920[blurred];'
              '[original]scale=1080:-1[center];'
              '[blurred][center]overlay=(W-w)/2:(H-h)/2[base];'
              '[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];'
              '[base][watermark]overlay=W-w-50:H-h-400[v1];'
              '[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p';
        } else {
          // For portrait videos, just add watermark
          filterComplex = '[0:v]scale=1080:1920:force_original_aspect_ratio=decrease[base];'
              '[1:v]format=rgba,colorchannelmixer=aa=0.5[watermark];'
              '[base][watermark]overlay=W-w-50:H-h-400[v1];'
              '[v1]drawtext=text=$usernameText:fontcolor=white:fontsize=24:x=W-tw-50:y=H-400:box=1:boxcolor=black@0.7:boxborderw=5,format=yuv420p';
        }
      }

      debugPrint('Using filter: $filterComplex');
      
      // Second pass: apply filters and re-encode with VideoToolbox optimized settings
      final convertCommand = '-i "$tempOutputPath" -i "$logoPath" -filter_complex "$filterComplex" '
          '-c:v h264_videotoolbox -b:v 8M -maxrate 10M -bufsize 10M '
          '-allow_sw 1 -realtime false -fps_mode passthrough '
          '-movflags +faststart -video_track_timescale 30000 '
          '-c:a aac -b:a 192k "$outputPath"';
      final convertSession = await FFmpegKit.execute(convertCommand);
      final convertReturnCode = await convertSession.getReturnCode();

      // Clean up temp files
      if (await File(tempOutputPath).exists()) {
        await File(tempOutputPath).delete();
      }
      if (await File(logoPath).exists()) {
        await File(logoPath).delete();
      }

      if (ReturnCode.isSuccess(convertReturnCode)) {
        debugPrint('Video conversion successful');
        return outputPath;
      } else {
        final logs = await convertSession.getLogs();
        debugPrint('FFmpeg conversion failed: ${logs.map((l) => l.getMessage()).join("\n")}');
        return null;
      }
    } catch (e, stack) {
      debugPrint('Error capturing clip: $e');
      debugPrint('Stack trace: $stack');
    }
    return null;
  }

  Future<void> _sharePreview(BuildContext context) async {
    BuildContext? dialogContext;
    try {
      // Pause the video first
      if (widget.playerController != null) {
        if (widget.playerController is standard_player.VideoPlayerController) {
          await widget.playerController.pause();
        } else if (widget.playerController is vr_player.VideoPlayerController) {
          await widget.playerController.pause();
        }
      }

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext ctx) {
          dialogContext = ctx;
          return const AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Preparing video clip...'),
              ],
            ),
          );
        },
      );

      final clipPath = await _captureVideoClip();
      
      // Pop loading dialog if it's still showing
      Navigator.of(dialogContext!).pop();

      if (clipPath != null) {
        final xFile = XFile(clipPath);
        await Share.shareXFiles(
          [xFile],
          text: 'Check out this amazing POV Reality video! https://pov-reality.com',
        );

        // Clean up temp file
        await File(clipPath).delete();
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to generate video clip')),
          );
        }
      }

      // Resume video playback after sharing is complete
      if (widget.playerController != null && context.mounted) {
        if (widget.playerController is standard_player.VideoPlayerController) {
          await widget.playerController.play();
        } else if (widget.playerController is vr_player.VideoPlayerController) {
          await widget.playerController.play();
        }
      }
    } catch (e) {
      debugPrint('Error in _sharePreview: $e');
      // Pop loading dialog if it's still showing
      if (dialogContext != null && context.mounted) {
        Navigator.of(dialogContext!).pop();
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing clip: ${e.toString()}')),
        );
      }
      // Make sure to resume video playback even if there's an error
      if (widget.playerController != null && context.mounted) {
        if (widget.playerController is standard_player.VideoPlayerController) {
          await widget.playerController.play();
        } else if (widget.playerController is vr_player.VideoPlayerController) {
          await widget.playerController.play();
        }
      }
    }
  }

  Widget _buildShareOption(String label, String iconPath, VoidCallback onTap, ThemeData theme) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.colorScheme.onSurface, width: 1),
            ),
            child: Center(
              child: SvgPicture.asset(
                iconPath,
                color: theme.colorScheme.onSurface,
                width: 32,
                height: 32,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 14,
              fontFamily: 'GilroyMedium',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildShareOption('Video Preview', 'assets/icons/nav_highlights.svg', () async {
                Navigator.pop(context);
                await _sharePreview(widget.parentContext);
              }, theme),
              _buildShareOption('Share App', 'assets/icons/share.svg', () {
                Navigator.pop(context);
                Share.share('Check out POV Reality - Download now: https://pov-reality.com');
              }, theme),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.center,
          child: Text(
            'Share',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: 'GilroyBold',
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}
