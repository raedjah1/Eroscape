import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:intl/intl.dart';
import 'package:pov/models/visions.dart';

class VisionCard extends StatefulWidget {
  final Vision vision;
  final VoidCallback onPressed;

  const VisionCard({
    Key? key,
    required this.vision,
    required this.onPressed,
  }) : super(key: key);

  @override
  _VisionCardState createState() => _VisionCardState();
}

class _VisionCardState extends State<VisionCard> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();

    if (widget.vision.url.isEmpty || !Uri.parse(widget.vision.url).isAbsolute) {
      // Handle invalid URL scenario by skipping video initialization
      print('Invalid or empty video URL');
    } else {
      _controller = VideoPlayerController.network(widget.vision.url)
        ..initialize().then((_) {
          setState(() {
            _isInitialized = true;
          });
        }).catchError((error) {
          // Handle error in video loading
          setState(() {
            _isInitialized = false;
          });
          print('Error initializing video: $error');
        });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onPressed,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVideoSection(),
            _buildInfoSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoSection() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: AspectRatio(
        aspectRatio: _isInitialized ? _controller.value.aspectRatio : 16 / 9,
        child: _isInitialized
            ? Stack(
          alignment: Alignment.topLeft,
          children: [
            VideoPlayer(_controller),
            if (widget.vision.live) _buildLiveBadge(),
            Positioned(
              top: 8,
              left: 8,
              child: _buildViewerCount(),
            ),
            if (widget.vision.isLocked)
              Center(
                child: Icon(
                  Icons.lock,
                  size: 48,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            VideoProgressIndicator(_controller, allowScrubbing: true),
          ],
        )
            : Image.asset(
          'assets/images/feature_highlight.png', // Fallback thumbnail
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.vision.title.isNotEmpty ? widget.vision.title : 'Untitled Vision',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 14.0,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              CircleAvatar(
                backgroundImage: widget.vision.creator?.profilePicUrl != null
                    ? NetworkImage(widget.vision.creator!.profilePicUrl!)
                    : const AssetImage('assets/images/feature_highlight.png') as ImageProvider,
                radius: 12,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.vision.creator?.username ?? 'Unknown Creator',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat.yMMMd().format(widget.vision.createdAt),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildLiveBadge() {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(4.0),
        ),
        child: const Text(
          'LIVE',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildViewerCount() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Row(
        children: [
          const Icon(Icons.remove_red_eye, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            '${widget.vision.views}K',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
