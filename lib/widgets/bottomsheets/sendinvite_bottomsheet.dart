import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/creator/creator_info_item.dart';
import 'package:pov/providers/ProfileProvider.dart';

class SendInviteBottomSheet extends StatefulWidget {
  final Function(Creator) onInvite;

  const SendInviteBottomSheet({
    Key? key,
    required this.onInvite,
  }) : super(key: key);

  @override
  _SendInviteBottomSheetState createState() => _SendInviteBottomSheetState();
}

class _SendInviteBottomSheetState extends State<SendInviteBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Creator> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (_searchController.text.isNotEmpty) {
      _performSearch();
    } else {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
    }
  }

  void _performSearch() {
    setState(() {
      _isSearching = true;
    });
    
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    profileProvider.searchCreators(_searchController.text).then((results) {
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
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
            child: _isSearching
                ? const Center(child: CircularProgressIndicator())
                : _buildCreatorList(theme),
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

  Widget _buildCreatorList(ThemeData theme) {
    return ListView.separated(
      shrinkWrap: true,
      itemCount: _searchResults.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _buildCreatorItem(_searchResults[index], theme);
      },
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
                  color: Colors.white,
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
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }
}