import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:numeral/numeral.dart';
import 'package:pov/models/creator.dart';

class CreatorHeader extends StatelessWidget {
  final Creator creator;

  const CreatorHeader({super.key, required this.creator});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        // Background image and profile picture
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Cover image
            creator.coverPicUrl != null
                ? Image.network(
                    creator.coverPicUrl!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: double.infinity,
                        height: 200,
                        color: theme.colorScheme.secondary,
                        child: Center(
                          child: Icon(Icons.error,
                              color: theme.colorScheme.onSecondary),
                        ),
                      );
                    },
                  )
                : Container(
                    width: double.infinity,
                    height: 200,
                    color: theme.colorScheme.secondary,
                  ),
            // Profile picture
            Positioned(
              bottom: -50,
              child: Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: theme.scaffoldBackgroundColor, width: 4),
                ),
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage: NetworkImage(creator.profilePicUrl ?? ''),
                  onBackgroundImageError: (exception, stackTrace) {
                    // Fallback to a default avatar icon if the image fails to load
                    return;
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 60),
        // Creator name and crown icon
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              creator.username ?? '',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(width: 5),
            if (creator.isVerified)
              Icon(Icons.verified, color: theme.colorScheme.primary, size: 20),
          ],
        ),
        const SizedBox(height: 5),
        // Subscriber count
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/icons/user.svg',
              color: theme.colorScheme.onSurface.withOpacity(0.7),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 6),
            Text(
              '${creator.subscribers.numeral()} Subscriber${creator.subscribers != 1 ? 's' : ''}',
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Creator bio
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            creator.bio ?? '',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontFamily: 'GilroyRegular',
            ),
          ),
        ),
        const SizedBox(height: 20),
        // Subscribe button
        ElevatedButton(
          onPressed: () {
            // TODO: Implement subscribe functionality
          },
          style: theme.elevatedButtonTheme.style?.copyWith(
            minimumSize: WidgetStateProperty.all(const Size(200, 45)),
            shape: WidgetStateProperty.all(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            )),
          ),
          child: Text(
            'SUBSCRIBE',
            style: theme.textTheme.labelLarge?.copyWith(
                fontFamily: 'GilroySemibold',
                fontSize: 16,
                color: Colors.white),
          ),
        ),
        const SizedBox(height: 20),
        // Tab bar
        DefaultTabController(
          length: 3,
          child: TabBar(
            tabs: const [
              Tab(text: 'Saved Visions'),
              Tab(text: 'POV Highlights'),
              Tab(text: 'Upcoming Events'),
            ],
            labelStyle: theme.textTheme.labelMedium,
            labelColor: theme.colorScheme.primary,
            unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.6),
            indicatorColor: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }
}
