import 'package:flutter/material.dart';
import 'package:pov/onboarding/selection_page.dart';
import 'package:pov/utils/vr_video_player.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:video_player_extra/video_player_extra.dart';

class PersonalizedFeaturePage extends StatefulWidget {
  const PersonalizedFeaturePage({super.key});

  @override
  _PersonalizedFeaturePageState createState() => _PersonalizedFeaturePageState();
}

class _PersonalizedFeaturePageState extends State<PersonalizedFeaturePage> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  void _initializeVideo() {
    try {
      _controller = VideoPlayerController.asset(
        'https://streams.bitmovin.com/cpopiml100s5p8qimkkg/manifest.m3u8',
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
          // Image.asset(
          //   'assets/images/onboarding_1_background.png',
          //   fit: BoxFit.cover,
          //   width: double.infinity,
          //   height: double.infinity,
          // ),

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

          // Rest of the UI
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'A Fully Personalized \nExperience!',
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
                              TextSpan(
                                text: 'AI-powered recommendations ',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                              TextSpan(text: 'tailored to '),
                              TextSpan(
                                text: 'your interests.',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                            ],
                          ),
                        ),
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
                              TextSpan(text: 'Enjoy '),
                              TextSpan(
                                text: 'a curated viewing experience',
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
                              TextSpan(text: 'Earn '),
                              TextSpan(
                                text: 'rewards ',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                              TextSpan(text: 'and '),
                              TextSpan(
                                text: 'badges ',
                                style: TextStyle(fontFamily: 'GilroyBold'),
                              ),
                              TextSpan(text: 'to spice up your profile.'),
                            ],
                          ),
                        )
                            .animate(delay: 2400.ms)
                            .fadeIn(duration: 300.ms, curve: Curves.easeIn),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CustomBounceableButton(
                              text: 'Let\'s Go!',
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) => const SelectionPage()),
                                );
                              },
                              backgroundColor: const Color(0xFFA4D33B),
                              textColor: Colors.white,
                              fontSize: 24,
                              fontFamily: 'GilroyBold')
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
