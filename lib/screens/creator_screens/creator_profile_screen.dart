import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/creator/creator_app_bar.dart';
import 'package:pov/widgets/creator/creator_tab_bar.dart';
import 'package:pov/widgets/subscriptions/subscribe_button.dart';
import '../../widgets/creator/creator_cover_image.dart';
import '../../widgets/creator/creator_info_section.dart';
import 'creator_profile_picture.dart';

class CreatorProfileScreen extends StatefulWidget {
  final Creator creator;

  const CreatorProfileScreen({Key? key, required this.creator}) : super(key: key);

  @override
  _CreatorProfileScreenState createState() => _CreatorProfileScreenState();
}

class _CreatorProfileScreenState extends State<CreatorProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface, // Match the background color
      appBar: CreatorAppBar(),
      body: ListView(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              CreatorCoverImage(coverImageUrl: widget.creator.coverPicUrl),
              CreatorProfilePicture(profileImageUrl: widget.creator.profilePicUrl),
            ],
          ),
          const SizedBox(height: 72), // To account for the overlapping profile picture
          CreatorInfoSection(
            creatorName: widget.creator.username ?? 'Unknown Creator',
            subscriberCount: widget.creator.subscribers, // Pass as int
            bio: widget.creator.bio ?? 'No bio available',
            isVerified: widget.creator.isVerified,
          ),
          SubscribeButton(onSubscribe: () {
            print('Subscribed to ${widget.creator.username}');
          }),
          CreatorTabBar(tabController: _tabController),
        ],
      ),
    );
  }
}
