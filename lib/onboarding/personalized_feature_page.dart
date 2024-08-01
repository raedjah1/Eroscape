import 'package:flutter/material.dart';
import 'package:pov/onboarding/selection_page.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:vr_player/vr_player.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PersonalizedFeaturePage extends StatelessWidget {
  late VrPlayerController _vrPlayerController;

  PersonalizedFeaturePage({super.key});

  void onViewPlayerCreated(
    VrPlayerController controller,
    VrPlayerObserver observer,
  ) {
    _vrPlayerController = controller;
    _vrPlayerController.loadVideo(
      videoUrl:
          'https://streams.bitmovin.com/cpopiml100s5p8qimkkg/manifest.m3u8',
    );
    
    _vrPlayerController.setVolume(0);
    _vrPlayerController.play();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          VrPlayer(
            x: 0,
            y: 0,
            onCreated: onViewPlayerCreated,
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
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
                              TextSpan(text: 'Enjoy '),
                              TextSpan(
                                text: 'a curated viewing experience',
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
