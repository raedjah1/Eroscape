/// A sub-widget for displaying the thumbnail image of a vision.
/// This widget handles the display and styling of the thumbnail,
/// including loading the image from a URL.
library;

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/models/visions.dart';

class Thumbnail extends StatelessWidget {
  final double imgHeight;
  final double width;
  final Vision vision;

  const Thumbnail({super.key, 
    required this.imgHeight,
    required this.width,
    required this.vision,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: imgHeight,
      width: width + 10,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
        image: DecorationImage(
          image: CachedNetworkImageProvider(
            vision.thumbnail.isEmpty
                ? 'https://res.cloudinary.com/pov/image/upload/v1672475657/logo_krqxcd.jpg'
                : vision.thumbnail,
          ),
          fit: BoxFit.fill,
        ),
      ),
    );
  }
}
