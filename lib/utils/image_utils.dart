import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class ImageUtils {
  /// Safely build a cached network image with proper error handling and placeholders
  static Widget buildCachedNetworkImage({
    required String? imageUrl,
    required double width,
    required double height,
    BoxFit fit = BoxFit.cover,
    Widget? errorWidget,
    Widget? placeholderWidget,
    Color? backgroundColor,
  }) {
    // Default error widget
    Widget defaultErrorWidget = Container(
      width: width,
      height: height,
      color: backgroundColor ?? Colors.grey.shade800,
      child: Center(
        child: Icon(
          Icons.broken_image,
          color: Colors.white70,
          size: width > 100 ? 50 : (width > 50 ? 24 : 16),
        ),
      ),
    );

    // Default placeholder widget
    Widget defaultPlaceholderWidget = Container(
      width: width,
      height: height,
      color: backgroundColor ?? Colors.grey.shade800,
      child: Center(
        child: CircularProgressIndicator(
          color: Colors.white70,
          strokeWidth: width > 100 ? 3.0 : 2.0,
        ),
      ),
    );

    // If imageUrl is null or empty, return error widget
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: backgroundColor ?? Colors.grey.shade800,
        child: Center(
          child: Icon(
            Icons.image,
            color: Colors.white70,
            size: width > 100 ? 50 : (width > 50 ? 24 : 16),
          ),
        ),
      );
    }

    // If imageUrl is valid, return CachedNetworkImage
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      width: width,
      height: height,
      errorWidget: (context, url, error) => errorWidget ?? defaultErrorWidget,
      placeholder: (context, url) => placeholderWidget ?? defaultPlaceholderWidget,
    );
  }

  /// Safely build a profile avatar with proper error handling and placeholders
  static Widget buildProfileAvatar({
    required String? profilePicUrl,
    required double radius,
    Color? backgroundColor,
  }) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Colors.grey.shade800.withOpacity(0.5),
      child: _buildProfileAvatarContent(profilePicUrl, radius),
    );
  }

  /// Helper method to build the content of profile avatar
  static Widget _buildProfileAvatarContent(String? profilePicUrl, double radius) {
    if (profilePicUrl == null || profilePicUrl.isEmpty) {
      return Icon(
        Icons.person,
        color: Colors.white70,
        size: radius * 1.2,
      );
    }

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: profilePicUrl,
        fit: BoxFit.cover,
        width: radius * 2,
        height: radius * 2,
        errorWidget: (context, url, error) => Icon(
          Icons.person,
          color: Colors.white70,
          size: radius * 1.2,
        ),
        placeholder: (context, url) => Center(
          child: SizedBox(
            width: radius,
            height: radius,
            child: CircularProgressIndicator(
              strokeWidth: radius > 20 ? 2.5 : 1.5,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
} 