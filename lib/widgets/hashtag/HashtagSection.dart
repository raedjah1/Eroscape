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
  List<String> user_interests = [];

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
            length: user_interests.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: Theme.of(context).colorScheme.surface,
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: user_interests.isEmpty ? 'Add hashtags...' : '',
              hintStyle: TextStyle(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6)),
            ),
            onTagChanged: (newValue) {
              setState(() {
                user_interests.add(newValue);
              });

              widget.onChange(newValue);
            },
            tagBuilder: (context, index) => TagChip(
              index: index,
              label: user_interests[index],
              onDeleted: (int deletedIndex) {
                setState(() {
                  user_interests.removeAt(deletedIndex);
                });
                
                widget.onDelete(deletedIndex);
              },
            ),
            suggestionBuilder: (context, state, data, index, length, highlight, suggestionValid) => ListTile(
              key: ObjectKey(data),
              title: Text(data),
              onTap: () {
                widget.onChange(data);
                state.closeSuggestionBox();
                state.resetTextField();
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty) {
                return widget.profileProvider.searchInterests(query).then((interests) {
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
}