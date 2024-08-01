import 'package:flutter/material.dart';
import 'package:pov/onboarding/personalized_feature_page.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player/video_player.dart';

class EngageFeaturePage extends StatefulWidget {
  const EngageFeaturePage({super.key});

  @override
  _EngageFeaturePageState createState() => _EngageFeaturePageState();
}

class _EngageFeaturePageState extends State<EngageFeaturePage> {
  final _videoPlayerController =
      VideoPlayerController.asset('assets/videos/onboarding_2.mp4');
  ChewieController? _chewieController;
  bool _isVideoReady = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController,
      autoPlay: true,
      looping: true,
      showControls: false, // Hide default controls
    );

    _chewieController?.setVolume(0.0);
    _videoPlayerController.addListener(_onVideoReady);

    setState(() {});
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  void _onVideoReady() {
    if (_videoPlayerController.value.isPlaying && !_isVideoReady) {
      setState(() {
        _isVideoReady = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Image.asset(
            'assets/images/onboarding_2_background.png',
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),

          // Video player
          AnimatedOpacity(
            opacity: _isVideoReady ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 500),
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                    width: _chewieController!
                        .videoPlayerController.value.size.width,
                    height: _chewieController!
                        .videoPlayerController.value.size.height,
                    child: Chewie(controller: _chewieController!)),
              ),
            ),
          ),
          // Overlay
          IgnorePointer(
            child: Container(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height,
              color: Colors.black.withOpacity(0.2),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Engage and Interact with Creators & Fans!',
                    style: TextStyle(
                      color: const Color(0xFFA4D33B),
                      fontFamily: 'AllRoundGothicBold',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          blurRadius: 10.0,
                          color: Colors.black.withOpacity(0.5),
                          offset: const Offset(2, 2),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 500.ms),
                  Column(
                    children: [
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontFamily: 'GilroyRegular',
                            color: Colors.white,
                            fontSize: 24,
                            shadows: [
                              Shadow(
                                blurRadius: 10.0,
                                color: Colors.black.withOpacity(0.5),
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          children: const <TextSpan>[
                            TextSpan(text: 'Add '),
                            TextSpan(
                              text: 'likes ',
                              style: TextStyle(fontFamily: 'GilroyBold'),
                            ),
                            TextSpan(text: 'and '),
                            TextSpan(
                              text: 'comments',
                              style: TextStyle(fontFamily: 'GilroyBold'),
                            ),
                          ],
                        ),
                      )
                          .animate(delay: 800.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeIn),
                      const SizedBox(height: 128),
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontFamily: 'GilroyRegular',
                            color: Colors.white,
                            fontSize: 24,
                            shadows: [
                              Shadow(
                                blurRadius: 10.0,
                                color: Colors.black.withOpacity(0.5),
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          children: const <TextSpan>[
                            TextSpan(text: 'to support '),
                            TextSpan(
                              text: 'your favorite creators',
                              style: TextStyle(fontFamily: 'GilroyBold'),
                            ),
                          ],
                        ),
                      )
                          .animate(delay: 1600.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeIn),
                      const SizedBox(height: 128),
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontFamily: 'GilroyRegular',
                            color: Colors.white,
                            fontSize: 24,
                            shadows: [
                              Shadow(
                                blurRadius: 10.0,
                                color: Colors.black.withOpacity(0.5),
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          children: const <TextSpan>[
                            TextSpan(text: 'influence streams with '),
                            TextSpan(
                              text: 'live polls',
                              style: TextStyle(fontFamily: 'GilroyBold'),
                            ),
                            TextSpan(text: '.'),
                          ],
                        ),
                      )
                          .animate(delay: 2400.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeIn),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CustomBounceableButton(
                              text: 'Next',
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          PersonalizedFeaturePage()),
                                );
                              },
                              backgroundColor: const Color(0xFF94ADB8),
                              textColor: Colors.white,
                              fontSize: 24,
                              fontFamily: 'GilroyRegular')
                          .animate(delay: 3200.ms)
                          .fadeIn(duration: 500.ms),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
