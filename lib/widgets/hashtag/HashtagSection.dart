import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/hashtag/tag_chip.dart';
import 'package:super_tag_editor/tag_editor.dart';
import 'package:pov/themes/app_fonts.dart';

class HashtagSection extends StatefulWidget {
  final Function(int) onDelete;
  final Function(String) onChange;
  final ProfileProvider profileProvider;

  const HashtagSection({
    super.key,
    required this.onDelete,
    required this.onChange,
    required this.profileProvider,
  });

  @override
  _HashtagSectionState createState() => _HashtagSectionState();
}

class _HashtagSectionState extends State<HashtagSection> {
  List<String> userInterests = [];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(8),
          child: TagEditor(
            length: userInterests.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: Theme.of(context).colorScheme.surface,
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: userInterests.isEmpty ? 'Add Hashtags...' : '',
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onTagChanged: (newValue) {
              if (newValue.length > 3) {
                if (!userInterests.contains(newValue.toLowerCase())) {
                  setState(() {
                    userInterests.add(newValue.toLowerCase());
                  });
                }

                widget.onChange(newValue.toLowerCase());
              }

              // Show alert if adding hashtag fails
              if (newValue.length <= 3) {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: const Text('Invalid Hashtag'),
                      content: const Text('Hashtags must be longer than 3 characters.'),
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
                setState(() {
                  userInterests.removeAt(deletedIndex);
                });
                
                widget.onDelete(deletedIndex);
              },
            ),
            suggestionBuilder: (context, state, data, index, length, highlight, suggestionValid) => ListTile(
              key: ObjectKey(data),
              title: Text(data),
              onTap: () {
                if (data.isNotEmpty) {
                  if (!userInterests.contains(data.toLowerCase())) {
                    setState(() {
                      userInterests.add(data.toLowerCase());
                    });
                  }
                  
                  widget.onChange(data.toLowerCase());
                  state.closeSuggestionBox();
                  state.resetTextField();
                }
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty && query.length > 2) {
                return widget.profileProvider.searchInterests(query).then((interests) {
                  List<String> suggestions = interests.map((interest) => interest.name).toList();
                  if (!suggestions.contains(query) && query.length > 3) {
                    suggestions.insert(0, query);
                  }
                  return suggestions;
                });
              }
              return Future.value([]);
            },
          ),
        ),
      ],
    );
  }
}