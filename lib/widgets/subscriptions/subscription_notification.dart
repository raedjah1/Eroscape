import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/spectator.dart';

class SubscriptionNotification extends StatelessWidget {
  final dynamic user; // Can be Creator or Spectator
  final bool isNewSubscriber; // true if this user subscribed to you, false if you subscribed to them
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  const SubscriptionNotification({
    super.key,
    required this.user,
    required this.isNewSubscriber,
    required this.onDismiss,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Extract user info based on the type
    final String username = user is Creator 
        ? (user as Creator).username 
        : (user is Spectator ? (user as Spectator).user?.username ?? 'User' : 'User');
        
    final String profilePicUrl = user is Creator
        ? (user as Creator).profilePicUrl ?? ''
        : (user is Spectator ? (user as Spectator).user?.profilePicUrl ?? '' : '');
        
    final bool isVerified = user is Creator 
        ? (user as Creator).isVerified ?? false
        : false;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: theme.colorScheme.primary.withOpacity(0.05),
            highlightColor: theme.colorScheme.primary.withOpacity(0.05),
            child: Dismissible(
              key: Key('subscription_$username'),
              direction: DismissDirection.horizontal,
              onDismissed: (_) => onDismiss(),
              background: Container(
                color: theme.colorScheme.primary.withOpacity(0.05),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 20),
                child: Icon(
                  Icons.check_circle_outline,
                  color: theme.colorScheme.primary,
                ),
              ),
              secondaryBackground: Container(
                color: theme.colorScheme.primary.withOpacity(0.05),
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: Icon(
                  Icons.close,
                  color: theme.colorScheme.primary.withOpacity(0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    // Profile picture with decoration
                    Hero(
                      tag: 'profile_$username',
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              theme.colorScheme.primary.withOpacity(0.1),
                              theme.colorScheme.primary.withOpacity(0.2),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withOpacity(0.1),
                              blurRadius: 8,
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(2), // Border width
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(25),
                          child: profilePicUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: profilePicUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: theme.colorScheme.primary.withOpacity(0.1),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: theme.colorScheme.primary.withOpacity(0.1),
                                    child: Icon(
                                      Icons.person,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                )
                              : Container(
                                  color: theme.colorScheme.primary.withOpacity(0.1),
                                  child: Icon(
                                    Icons.person,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Username with verified badge if applicable
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  username,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isVerified)
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.verified,
                                    size: 14,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                            ],
                          ),
                          
                          const SizedBox(height: 4),
                          
                          // Subscription message
                          Text(
                            isNewSubscriber
                                ? 'Just subscribed to your channel!'
                                : 'You are now following this creator',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                          
                          const SizedBox(height: 4),
                          
                          // Time indicator and badge
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'New',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Just now',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Close button
                    Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        icon: Icon(
                          Icons.close,
                          size: 16,
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                        onPressed: onDismiss,
                        splashRadius: 20,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
} 