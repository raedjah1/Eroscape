import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/visions.dart';

class TrendingVisionCard extends StatefulWidget {
  final Vision vision;
  final VoidCallback onPressed;
  final VoidCallback onShare;

  const TrendingVisionCard({
    super.key,
    required this.vision,
    required this.onPressed,
    required this.onShare,
  });

  @override
  _TrendingVisionCardState createState() => _TrendingVisionCardState();
}

class _TrendingVisionCardState extends State<TrendingVisionCard> {
  bool _isLiked = false;
  late int _likesCount;

  @override
  void initState() {
    super.initState();
    // Initialize like state and count from the Vision model
    _isLiked =
        false; // Assuming the Vision model does not have a direct field for checking if the user liked it
    _likesCount = widget.vision.likes;
  }

  void _toggleLike() async {
    setState(() {
      _isLiked = !_isLiked;
      _isLiked ? _likesCount++ : _likesCount--;
    });

    // Assuming your API has an endpoint to handle likes
    final response = await http.post(
      Uri.parse(
          '${widget.vision.url}/like'), // Assuming the like endpoint is appended to the vision URL
      headers: {
        'Authorization':
            'Token YOUR_AUTH_TOKEN_HERE', // You should pass the user's auth token here
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'like': _isLiked, // Send whether the vision is liked or not
      }),
    );

    if (response.statusCode != 200) {
      // Revert the like if the request failed
      setState(() {
        _isLiked = !_isLiked;
        _isLiked ? _likesCount-- : _likesCount++;
      });
      // You might also want to show an error message to the user
      print('Failed to like/unlike the vision: ${response.body}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDarkMode = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: widget.onPressed,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.0),
          child: AspectRatio(
            aspectRatio: 16 / 9, // Aspect ratio for consistent size
            child: Stack(
              children: [
                // Background Image/Video Thumbnail
                CachedNetworkImage(
                  imageUrl: widget.vision.thumbnail.isNotEmpty
                      ? widget.vision.thumbnail
                      : 'assets/images/trending.png',
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Image.asset(
                    'assets/images/trending.jpg',
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                // Conditional Gradient Overlay
                if (isDarkMode)
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.black54,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                // Vision Details
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize
                          .min, // Ensures column does not exceed bounds
                      children: [
                        Text(
                          widget.vision.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: isDarkMode
                                ? Colors.white
                                : colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8.0),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              child: ClipOval(
                                child: widget.vision.creator?.profilePicUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: widget
                                            .vision.creator!.profilePicUrl!,
                                        fit: BoxFit.cover,
                                        width: 28,
                                        height: 28,
                                        errorWidget: (context, url, error) =>
                                            Image.asset(
                                          'assets/images/default_avatar.png',
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Image.asset(
                                        'assets/images/default_avatar.png',
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: Text(
                                widget.vision.creator?.username ??
                                    'Unknown Creator',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isDarkMode
                                      ? Colors.white
                                      : colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (widget.vision.creator?.isVerified == true)
                              Icon(
                                Icons.check_circle,
                                color: isDarkMode
                                    ? Colors.blueAccent
                                    : colorScheme.primary,
                                size: 16.0,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        Row(
                          children: [
                            _buildIconText(
                              icon: Icons.visibility,
                              text: '${widget.vision.views} views',
                              color: isDarkMode
                                  ? colorScheme.onSurface.withOpacity(0.7)
                                  : colorScheme.onSurface.withOpacity(0.7),
                            ),
                            const SizedBox(width: 16.0),
                            _buildLikeButton(
                              isLiked: _isLiked,
                              onPressed: _toggleLike,
                              color: _isLiked
                                  ? colorScheme.primary
                                  : (isDarkMode
                                      ? colorScheme.onSurface.withOpacity(0.7)
                                      : colorScheme.onSurface.withOpacity(0.9)),
                              text: '$_likesCount likes',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (widget.vision.live)
                              _buildBadge(
                                text: 'LIVE',
                                color: Colors.redAccent,
                              ),
                            if (widget.vision.isLocked)
                              Icon(
                                Icons.lock,
                                color: isDarkMode
                                    ? Colors.white70
                                    : colorScheme.onSurface.withOpacity(0.7),
                                size: 20.0,
                              ),
                            IconButton(
                              icon: SvgPicture.asset(
                                'assets/icons/share.svg',
                                color: isDarkMode
                                    ? Colors.white70
                                    : colorScheme.onSurface.withOpacity(0.7),
                                width: 20.0,
                              ),
                              onPressed: widget.onShare,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconText({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16.0),
        const SizedBox(width: 4.0),
        Text(
          text,
          style: TextStyle(color: color),
        ),
      ],
    );
  }

  Widget _buildLikeButton({
    required bool isLiked,
    required VoidCallback onPressed,
    required Color color,
    required String text,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Row(
        children: [
          Icon(
            isLiked ? Icons.thumb_up_alt : Icons.thumb_up_alt_outlined,
            color: color,
            size: 16.0,
          ),
          const SizedBox(width: 4.0),
          Text(
            text,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge({
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
