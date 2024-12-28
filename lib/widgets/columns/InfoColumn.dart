/// A sub-widget for displaying the info column of a vision block.
/// This widget includes the title, views, creation time, and
/// combines the creator info sub-widget.
library;

import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:numeral/numeral.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';

import '../../utils/text_styles.dart';

class InfoColumn extends StatelessWidget {
  final Vision vision;
  final bool preview;

  const InfoColumn({super.key, 
    required this.vision,
    required this.preview,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          vision.title,
          style: titleTextStyle,
          softWrap: true,
        ),
        const SizedBox(height: 5),
        Text(
          '${vision.views.numeral()} views. ${timeago.format(vision.createdAt)}',
          style: timeTextStyle,
          overflow: TextOverflow.fade,
          softWrap: true,
        ),
        const SizedBox(height: 13),
        CreatorInfoItem(
          creator: vision.creator!,
          isHost: preview,
        ),
      ],
    );
  }
}
