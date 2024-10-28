import 'package:flutter/material.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:super_tag_editor/tag_editor.dart';
import 'package:pov/widgets/hashtag/tag_chip.dart';
import 'package:provider/provider.dart';

class FilterSortScreen extends StatefulWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final bool draftsOnly;
  final String sortBy;
  final List<String> hashtags;

  const FilterSortScreen({
    Key? key,
    this.startDate,
    this.endDate,
    this.draftsOnly = false,
    this.sortBy = 'Newest',
    this.hashtags = const [],
  }) : super(key: key);

  @override
  _FilterSortScreenState createState() => _FilterSortScreenState();
}

class _FilterSortScreenState extends State<FilterSortScreen> {
  late DateTime? _tempStartDate;
  late DateTime? _tempEndDate;
  late bool _tempDraftsOnly;
  late String _tempSortBy;
  late List<String> _tempHashtags;
  final FocusNode _hashtagFocusNode = FocusNode();
  final TextEditingController _hashtagController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tempStartDate = widget.startDate;
    _tempEndDate = widget.endDate;
    _tempDraftsOnly = widget.draftsOnly;
    _tempSortBy = widget.sortBy;
    _tempHashtags = List.from(widget.hashtags);
  }

  @override
  void dispose() {
    _hashtagFocusNode.dispose();
    _hashtagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final apiService = Provider.of<APIIntegrationService>(context, listen: false);

    return GestureDetector(
      onTap: () {
        // Dismiss keyboard when tapping outside
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Filter and Sort', style: TextStyle(color: Colors.white)),
          leading: IconButton(
            icon: Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Filter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                _buildDateRangeField(),
                SizedBox(height: 10),
                _buildHashtagSection(apiService),
                SizedBox(height: 10),
                _buildToggleField('Drafts Only', _tempDraftsOnly, (value) {
                  setState(() {
                    _tempDraftsOnly = value;
                  });
                }),
                SizedBox(height: 20),
                Text('Sort', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                _buildSortField(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.all(16),
          child: ElevatedButton(
            child: Text('Apply Changes'),
            onPressed: () {
              Navigator.of(context).pop({
                'startDate': _tempStartDate,
                'endDate': _tempEndDate,
                'draftsOnly': _tempDraftsOnly,
                'sortBy': _tempSortBy,
                'hashtags': _tempHashtags,
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHashtagSection(APIIntegrationService apiService) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter by Hashtags',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFamily: AppFonts.gilroyMedium,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF343434),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(8),
          child: TagEditor(
            controller: _hashtagController,
            focusNode: _hashtagFocusNode,
            length: _tempHashtags.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: const Color(0xFF343434),
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: _tempHashtags.isEmpty ? 'Add hashtags...' : '',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
            ),
            onSubmitted: (value) {
              // Handle keyboard done button
              if (value.isNotEmpty) {
                setState(() {
                  _tempHashtags.add(value);
                });
                _hashtagController.clear();
              }
              _hashtagFocusNode.unfocus();
            },
            onTagChanged: (newValue) {
              setState(() {
                _tempHashtags.add(newValue);
              });
            },
            tagBuilder: (context, index) => TagChip(
              index: index,
              label: _tempHashtags[index],
              onDeleted: _onDeleteHashtag,
            ),
            suggestionBuilder: (context, state, data, index, length, highlight, suggestionValid) => ListTile(
              key: ObjectKey(data),
              title: Text(data, style: TextStyle(color: Colors.white)),
              onTap: () {
                setState(() {
                  _tempHashtags.add(data);
                });
                state.closeSuggestionBox();
                state.resetTextField();
                _hashtagFocusNode.unfocus(); // Dismiss keyboard after selecting suggestion
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty) {
                return apiService.profileService.searchInterests(query).then((interests) {
                  return interests.map((interest) => interest.name).toList();
                });
              }
              return Future.value([]);
            },
          ),
        ),
      ],
    );
  }

  void _onDeleteHashtag(index) {
    setState(() {
      _tempHashtags.removeAt(index);
    });
  }

  Widget _buildDateRangeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Date Range', style: TextStyle(color: Colors.white, fontFamily: AppFonts.gilroyMedium)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(true),
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF343434),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _tempStartDate != null ? '${_tempStartDate!.day}/${_tempStartDate!.month}/${_tempStartDate!.year}' : 'From',
                        style: TextStyle(color: Colors.white),
                      ),
                      Icon(Icons.calendar_today, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(false),
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF343434),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _tempEndDate != null ? '${_tempEndDate!.day}/${_tempEndDate!.month}/${_tempEndDate!.year}' : 'To',
                        style: TextStyle(color: Colors.white),
                      ),
                      Icon(Icons.calendar_today, color: Colors.white),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontFamily: AppFonts.gilroyMedium,
              fontSize: 16,
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSortField() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _tempSortBy,
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _tempSortBy = newValue;
              });
            }
          },
          items: ['Newest', 'Oldest', 'Most Views', 'Most Likes', 'Most Tips']
              .map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value, style: TextStyle(color: Colors.white)),
            );
          }).toList(),
          dropdownColor: const Color(0xFF343434),
          style: TextStyle(color: Colors.white),
          icon: Icon(Icons.arrow_drop_down, color: Colors.white),
        ),
      ),
    );
  }

  void _selectDate(bool isStartDate) {
    showDatePicker(
      context: context,
      initialDate: isStartDate ? (_tempStartDate ?? DateTime.now()) : (_tempEndDate ?? DateTime.now()),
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
