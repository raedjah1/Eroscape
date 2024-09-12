import 'package:flutter/material.dart';
import 'package:pov/onboarding/engage_feature_page.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player_extra/video_player_extra.dart';

class ExperiencesFeaturePage extends StatefulWidget {
  const ExperiencesFeaturePage({super.key});

  @override
  _ExperiencesFeaturePageState createState() => _ExperiencesFeaturePageState();
}

class _ExperiencesFeaturePageState extends State<ExperiencesFeaturePage> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  void _initializeVideo() {
    try {
      _controller = VideoPlayerController.network(
        'https://streams.bitmovin.com/cpopj5l100s5p8qimklg/manifest.m3u8',
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          mediaFormat: MediaFormat.VR2D360,
        ),
      )..initialize().then((_) {
        _controller.play();
        _controller.setLooping(true);
      }).catchError((error) {
        print('Error initializing video: $error');
        // Show error message to user
      });
    } catch (e) {
      print('Exception during video initialization: $e');
      // Show error message to user
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Image.asset(
              'assets/images/onboarding_1_background.png',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),

          // Video player
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width,
                  height: MediaQuery.of(context).size.height,
                  child: VRVideoPlayer(
                    controller: _controller,
                    mediaFormat: MediaFormat.VR2D360,
                  ),
                ),
              ),
            ),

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
                    'Discover Amazing POV experiences!',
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
                  ),
                  IgnorePointer(
                    child: Column(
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
                              TextSpan(text: 'Explore '),
                              TextSpan(
                                text: 'live streams ',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                              TextSpan(text: 'and '),
                              TextSpan(
                                text: 'visions',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                            ],
                          ),
                        )
                        .animate(delay: 1000.ms)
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
                              TextSpan(text: 'from creators '),
                              TextSpan(
                                text: 'around the world',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                            ],
                          ),
                        )
                        .animate(delay: 1800.ms)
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
                              TextSpan(text: 'right at '),
                              TextSpan(
                                text: 'your fingertips',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                              TextSpan(text: '.'),
                            ],
                          ),
                        )
                        .animate(delay: 2600.ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeIn),
                      ],
                    ),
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
                                          const EngageFeaturePage()),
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
