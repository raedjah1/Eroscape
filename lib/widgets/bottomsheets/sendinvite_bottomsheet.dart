import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';

class SendInviteBottomSheet extends StatefulWidget {
  final List<Creator> creators;
  final Function(Creator) onInvite;

  const SendInviteBottomSheet({
    super.key,
    required this.creators,
    required this.onInvite,
  });

  @override
  _SendInviteBottomSheetState createState() => _SendInviteBottomSheetState();
}

class _SendInviteBottomSheetState extends State<SendInviteBottomSheet> {
  late List<Creator> _filteredCreators;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredCreators = widget.creators;
    _searchController.addListener(_filterCreators);
  }

  void _filterCreators() {
    setState(() {
      _filteredCreators = widget.creators
          .where((creator) => creator.username!.toLowerCase().contains(_searchController.text.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, theme),
          const SizedBox(height: 16),
          _buildSearchField(theme),
          const SizedBox(height: 16),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _filteredCreators.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _buildCreatorItem(_filteredCreators[index], theme);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          'SEND INVITE:',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.onSurface.withOpacity(0.1)),
      ),
      child: TextField(
        controller: _searchController,
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: 'Search Creator',
          hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
          border: InputBorder.none,
          icon: Icon(Icons.search, color: theme.colorScheme.onSurface.withOpacity(0.5)),
        ),
      ),
    );
  }

  Widget _buildCreatorItem(Creator creator, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.onSurface.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: CreatorInfoItem(creator: creator),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: ElevatedButton(
            onPressed: () => widget.onInvite(creator),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Invite',
              style: theme.textTheme.labelLarge?.copyWith(
                fontFamily: AppFonts.gilroyRegular,
                color: Colors.white
              ),
            ),
          ),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}