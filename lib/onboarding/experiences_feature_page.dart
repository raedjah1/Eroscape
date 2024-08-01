import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pov/onboarding/engage_feature_page.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:video_360/video_360.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ExperiencesFeaturePage extends StatefulWidget {
  const ExperiencesFeaturePage({super.key});

  @override
  _ExperiencesFeaturePageState createState() => _ExperiencesFeaturePageState();
}

class _ExperiencesFeaturePageState extends State<ExperiencesFeaturePage> {
  bool _isVideoReady = false;
  bool _showVideo = false;
  Video360Controller? controller;

  @override
  void initState() {
    super.initState();
    _delayedVideoStart();
  }

  void _delayedVideoStart() {
    Future.delayed(const Duration(milliseconds: 250), () {
      setState(() {
        _showVideo = true;
      });
    });
  }

  _onVideo360ViewCreated(Video360Controller? controller) async {
    this.controller = controller;
    await this.controller?.play();

    setState(() {
      _isVideoReady = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Video player
          if (_showVideo)
            Video360View(
              key: const Key('onboarding1video'),
              onVideo360ViewCreated: _onVideo360ViewCreated,
              isRepeat: true,
              url:
                  'https://streams.bitmovin.com/cpopj5l100s5p8qimklg/manifest.m3u8',
              onPlayInfo: (Video360PlayInfo info) {
                if (mounted) {
                  setState(() {
                    _isVideoReady = true;
                  });
                }
              },
            ),

          // Background image
          AnimatedOpacity(
            opacity: _isVideoReady ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 1500),
            child: Image.asset(
              'assets/images/onboarding_1_background.png',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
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
                  // .animate().fadeIn(duration: 500.ms),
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
                        ),
                        // .animate(delay: 1000.ms)
                        // .fadeIn(duration: 300.ms, curve: Curves.easeIn),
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
                        ),
                        // .animate(delay: 1800.ms)
                        // .fadeIn(duration: 300.ms, curve: Curves.easeIn),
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
                        // .animate(delay: 2600.ms)
                        // .fadeIn(duration: 300.ms, curve: Curves.easeIn),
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
