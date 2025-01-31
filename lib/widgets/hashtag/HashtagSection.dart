import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/hashtag/tag_chip.dart';
import 'package:super_tag_editor/tag_editor.dart';
import 'package:pov/themes/app_fonts.dart';

class HashtagSection extends StatefulWidget {
  final Function(int) onDelete;
  final Function(String) onChange;
  final ProfileProvider profileProvider;
  final List<String>? initialHashtags;
  final String searchType;

  const HashtagSection({
    super.key,
    required this.onDelete,
    required this.onChange,
    required this.profileProvider,
    this.initialHashtags,
    this.searchType = 'interests',
  });

  @override
  _HashtagSectionState createState() => _HashtagSectionState();
}

class _HashtagSectionState extends State<HashtagSection> {
  List<String> userInterests = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialHashtags != null) {
      userInterests = List.from(widget.initialHashtags!);
    }
  }

  @override
  void didUpdateWidget(HashtagSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialHashtags != null && 
        widget.initialHashtags!.length != userInterests.length) {
      setState(() {
        userInterests = List.from(widget.initialHashtags!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF343434),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(8),
          child: TagEditor(
            length: userInterests.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: const Color(0xFF343434),
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: userInterests.isEmpty ? widget.searchType == 'creators' ? 'Add creators...' : 'Add hashtags...' : '',
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onTagChanged: (newValue) {
              if (newValue.length > 3) {
                final lowerValue = newValue.toLowerCase();
                if (!userInterests.contains(lowerValue)) {
                  setState(() {
                    userInterests.add(lowerValue);
                  });
                  widget.onChange(lowerValue);
                }
              } else {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: const Text('Invalid Input'),
                      content: Text(widget.searchType == 'creators' ? 'Creator username must be longer than 3 characters.' : 'Hashtags must be longer than 3 characters.'),
                      actions: <Widget>[
                        TextButton(
                          child: const Text('OK'),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    );
                  },
                );
              }
            },
            tagBuilder: (context, index) => TagChip(
              index: index,
              label: userInterests[index],
              onDeleted: (int deletedIndex) {
                widget.onDelete(deletedIndex);
              },
            ),
            suggestionBuilder: (context, state, data, index, length, highlight, suggestionValid) => ListTile(
              key: ObjectKey(data),
              title: Text(data),
              onTap: () {
                if (data.isNotEmpty) {
                  final lowerData = data.toLowerCase();
                  if (!userInterests.contains(lowerData)) {
                    setState(() {
                      userInterests.add(lowerData);
                    });
                    widget.onChange(lowerData);
                  }
                  state.closeSuggestionBox();
                  state.resetTextField();
                }
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty && query.length > 2) {
                if (widget.searchType == 'creators') {
                  return widget.profileProvider.searchCreators(query).then((creators) {
                    List<String> suggestions = creators
                        .where((creator) => creator.username != null)
                        .map((creator) => creator.username!)
                        .toList();
                    if (!suggestions.contains(query) && query.length > 3) {
                      suggestions.insert(0, query);
                    }
                    return suggestions;
                  });
                } else {
                  return widget.profileProvider.searchInterests(query).then((interests) {
                    List<String> suggestions = interests.map((interest) => interest.name).toList();
                    if (!suggestions.contains(query) && query.length > 3) {
                      suggestions.insert(0, query);
                    }
                    return suggestions;
                  });
                }
              }
              return Future.value([]);
            },
          ),
        ),
      ],
    );
  }
}