import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:super_tag_editor/tag_editor.dart';
import 'package:pov/widgets/hashtag/tag_chip.dart';
import 'package:provider/provider.dart';

class FilterSortScreen extends StatefulWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final String sortBy;
  final List<String> hashtags;
  final bool isFiltered;

  const FilterSortScreen({
    super.key,
    this.startDate,
    this.endDate,
    this.sortBy = 'Newest',
    this.hashtags = const [],
    this.isFiltered = false,
  });

  @override
  _FilterSortScreenState createState() => _FilterSortScreenState();
}

class _FilterSortScreenState extends State<FilterSortScreen> {
  late DateTime? _tempStartDate;
  late DateTime? _tempEndDate;
  late String _tempSortBy;
  late List<String> _tempHashtags;
  final FocusNode _hashtagFocusNode = FocusNode();
  final TextEditingController _hashtagController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tempStartDate = widget.startDate;
    _tempEndDate = widget.endDate;
    _tempSortBy = widget.sortBy;
    _tempHashtags = List.from(widget.hashtags);
  }

  @override
  void dispose() {
    _hashtagFocusNode.dispose();
    _hashtagController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _tempStartDate = null;
      _tempEndDate = null;
      _tempSortBy = 'Newest';
      _tempHashtags = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.secondary,
          elevation: 0,
          title: Text(
            'Filter and Sort',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyBold,
              fontSize: 20,
            ),
          ),
          leading: IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Column(
          children: [
            // Main scrollable content
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Filter',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontFamily: AppFonts.gilroyBold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDateRangeField(),
                      const SizedBox(height: 16),
                      _buildHashtagSection(apiService),
                      const SizedBox(height: 24),
                      Text(
                        'Sort',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontFamily: AppFonts.gilroyBold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSortField(),
                      // Add extra padding at the bottom to ensure content is scrollable above the buttons
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom buttons that stay above keyboard
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.isFiltered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: theme.colorScheme.primary),
                            ),
                          ),
                          onPressed: () {
                            _resetFilters();
                            Navigator.of(context).pop({
                              'startDate': null,
                              'endDate': null,
                              'sortBy': 'Newest',
                              'hashtags': <String>[],
                            });
                          },
                          child: Text(
                            'Remove Filters',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontFamily: AppFonts.gilroyBold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.of(context).pop({
                          'startDate': _tempStartDate,
                          'endDate': _tempEndDate,
                          'sortBy': _tempSortBy,
                          'hashtags': _tempHashtags,
                        });
                      },
                      child: const Text(
                        'Apply Changes',
                        style: TextStyle(
                          fontFamily: AppFonts.gilroyBold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHashtagSection(APIIntegrationService apiService) {
    final theme = Theme.of(context);
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter by Hashtags',
          style: TextStyle(
            fontFamily: AppFonts.gilroyMedium,
            color: theme.colorScheme.onSurface,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.onSurface.withOpacity(0.1),
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: TagEditor(
            controller: _hashtagController,
            focusNode: _hashtagFocusNode,
            length: _tempHashtags.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: theme.colorScheme.surface,
            padding: EdgeInsets.only(bottom: keyboardVisible ? 120 : 0),
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: _tempHashtags.isEmpty ? 'Add hashtags...' : '',
              hintStyle: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
              ),
            ),
            onSubmitted: (value) {
              if (value.isNotEmpty) {
                setState(() => _tempHashtags.add(value));
                _hashtagController.clear();
              }
              _hashtagFocusNode.unfocus();
            },
            onTagChanged: (newValue) {
              setState(() => _tempHashtags.add(newValue));
            },
            tagBuilder: (context, index) => TagChip(
              index: index,
              label: _tempHashtags[index],
              onDeleted: _onDeleteHashtag,
            ),
            suggestionBuilder: (context, state, data, index, length, highlight,
                    suggestionValid) =>
                ListTile(
              key: ObjectKey(data),
              title: Text(
                data,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                ),
              ),
              onTap: () {
                setState(() => _tempHashtags.add(data));
                state.closeSuggestionBox();
                state.resetTextField();
                _hashtagFocusNode.unfocus();
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty) {
                return apiService.profileService.searchInterests(query).then(
                    (interests) =>
                        interests.map((interest) => interest.name).toList());
              }
              return Future.value([]);
            },
          ),
        ),
      ],
    );
  }

  void _onDeleteHashtag(index) {
    setState(() => _tempHashtags.removeAt(index));
  }

  Widget _buildDateRangeField() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Date Range',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(true),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.onSurface.withOpacity(0.1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _tempStartDate != null
                            ? '${_tempStartDate!.day}/${_tempStartDate!.month}/${_tempStartDate!.year}'
                            : 'From',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      Icon(
                        Icons.calendar_today,
                        color: theme.colorScheme.onSurface,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(false),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.onSurface.withOpacity(0.1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _tempEndDate != null
                            ? '${_tempEndDate!.day}/${_tempEndDate!.month}/${_tempEndDate!.year}'
                            : 'To',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontFamily: AppFonts.gilroyMedium,
                        ),
                      ),
                      Icon(
                        Icons.calendar_today,
                        color: theme.colorScheme.onSurface,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildToggleField(String label, bool value, Function(bool) onChanged) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.onSurface.withOpacity(0.1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontFamily: AppFonts.gilroyMedium,
              fontSize: 16,
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildSortField() {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.onSurface.withOpacity(0.1),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _tempSortBy,
          isExpanded: true,
          icon: Icon(
            Icons.arrow_drop_down,
            color: theme.colorScheme.onSurface,
          ),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() => _tempSortBy = newValue);
            }
          },
          items: ['Newest', 'Oldest', 'Most Views', 'Most Likes', 'Most Tips']
              .map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(
                value,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyMedium,
                  fontSize: 16,
                ),
              ),
            );
          }).toList(),
          dropdownColor: theme.colorScheme.surface,
        ),
      ),
    );
  }

  void _selectDate(bool isStartDate) {
    showDatePicker(
      context: context,
      initialDate: isStartDate
          ? (_tempStartDate ?? DateTime.now())
          : (_tempEndDate ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    ).then((date) {
      if (date != null) {
        setState(() {
          if (isStartDate) {
            _tempStartDate = date;
          } else {
            _tempEndDate = date;
          }
        });
      }
    });
  }
}
