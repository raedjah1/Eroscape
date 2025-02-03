import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class CreatorProfilePicture extends StatelessWidget {
  final String? profileImageUrl;

  const CreatorProfilePicture({super.key, this.profileImageUrl});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      bottom: -50,
      left: MediaQuery.of(context).size.width / 2 - 50,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(),
            width: 4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: CircleAvatar(
          radius: 50,
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              image: DecorationImage(
                image: profileImageUrl != null && profileImageUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(profileImageUrl!)
                    : const AssetImage('assets/images/default_avatar.png')
                        as ImageProvider,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
