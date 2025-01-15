import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';

class VisionDescriptionBottomSheet extends StatelessWidget {
  final String description;
  final Creator host;
  final List<Creator> guests;
  final VoidCallback onReport;
  final VoidCallback onTip;

  const VisionDescriptionBottomSheet({
    super.key,
    required this.description,
    required this.host,
    required this.guests,
    required this.onReport,
    required this.onTip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context, theme),
            const SizedBox(height: 16),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontFamily: 'GilroyRegular',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Text(
              'Hosted By:',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontFamily: 'GilroyBold',
              ),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.center,
              child: CreatorInfoItem(creator: host, isHost: true),
            ),
            const SizedBox(height: 24),
            if (guests.isNotEmpty) ...[
              Text(
                'Guests:',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.tertiary,
                  fontFamily: 'GilroyBold',
                ),
              ),
              const SizedBox(height: 16),
              _buildGuestsGrid(theme),
            ],
            const SizedBox(height: 24),
            _buildReportButton(theme),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Description',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyBold',
          ),
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.attach_money, color: theme.colorScheme.primary),
              onPressed: onTip,
            ),
            IconButton(
              icon: Icon(Icons.flag_outlined, color: theme.colorScheme.error),
              onPressed: onReport,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuestsGrid(ThemeData theme) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 4,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: guests.length,
      itemBuilder: (context, index) {
        return Center(child: CreatorInfoItem(creator: guests[index]));
      },
    );
  }

  Widget _buildReportButton(ThemeData theme) {
    return InkWell(
      onTap: onReport,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.error.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Report',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.error,
            fontFamily: 'GilroyMedium',
          ),
        ),
      ),
    );
  }
}
