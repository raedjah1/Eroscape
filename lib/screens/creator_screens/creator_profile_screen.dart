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

  const CreatorProfileScreen({Key? key, required this.creator})
      : super(key: key);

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
      backgroundColor: theme.colorScheme.surface,
      appBar: CreatorAppBar(),
      body: ListView(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              CreatorCoverImage(coverImageUrl: widget.creator.coverPicUrl),
              CreatorProfilePicture(
                  profileImageUrl: widget.creator.profilePicUrl),
            ],
          ),
          const SizedBox(height: 72),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CreatorInfoSection(
                  creatorName: widget.creator.username ?? 'Unknown Creator',
                  subscriberCount: widget.creator.subscribers,
                  bio: widget.creator.bio ?? 'No bio available',
                  isVerified: widget.creator.isVerified,
                ),
                const SizedBox(height: 16),
                Center(
                  child: SubscribeButton(
                    onSubscribe: () {
                      print('Subscribed to ${widget.creator.username}');
                    },
                  ),
                ),
                const SizedBox(height: 16),
                CreatorTabBar(tabController: _tabController),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
