import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/screens/profile_screens/creator_profile_screen.dart';
import 'package:pov/screens/spectator_screens/profile_view_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class VisionDescriptionBottomSheet extends StatelessWidget {
  final String description;
  final Creator host;
  final List<Creator> guests;
  final VoidCallback onReport;
  final VoidCallback onTip;
  final List<String>? interests;

  const VisionDescriptionBottomSheet({
    super.key,
    required this.description,
    required this.host,
    required this.guests,
    required this.onReport,
    required this.onTip,
    this.interests,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(context, theme),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withOpacity(0.1),
                      ),
                    ),
                    child: Text(
                      description,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: 'GilroyRegular',
                        height: 1.5,
                        fontFamilyFallback: [
                          'Apple Color Emoji',
                          'Segoe UI Emoji',
                          'Noto Color Emoji',
                          'Android Emoji',
                          'EmojiSymbols'
                        ],
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        LocalizedText(
                          AppStrings.hostedBy,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontFamily: 'GilroyBold',
                          ),
                        ),
                        const SizedBox(height: 16),
                        CreatorInfoItem(creator: host, isHost: true),
                      ],
                    ),
                  ),
                  if (guests.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.tertiary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Guests',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.tertiary,
                              fontFamily: 'GilroyBold',
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildGuestsGrid(theme),
                        ],
                      ),
                    ),
                  ],
                  if (interests != null && interests!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      width: double.infinity,
                      child: Column(
                        children: [
                          Text(
                            'Interests',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontFamily: 'GilroyBold',
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: interests!.map((interest) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '#$interest',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontFamily: 'GilroyMedium',
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildReportButton(theme),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Description',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
          ),
        ),
        Row(
          children: [
            Material(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                icon:
                    Icon(Icons.attach_money, color: theme.colorScheme.primary),
                onPressed: onTip,
                tooltip: 'Tip',
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: theme.colorScheme.error.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                icon: Icon(Icons.flag_outlined, color: theme.colorScheme.error),
                onPressed: onReport,
                tooltip: 'Report',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuestsGrid(ThemeData theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: constraints.maxWidth > 400 ? 2 : 1,
            childAspectRatio: 4,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: guests.length,
          itemBuilder: (context, index) {
            return Center(child: CreatorInfoItem(creator: guests[index]));
          },
        );
      },
    );
  }

  Widget _buildReportButton(ThemeData theme) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onReport,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.error.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.flag_outlined,
                color: theme.colorScheme.error,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Report Content',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.error,
                  fontFamily: 'GilroyMedium',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
