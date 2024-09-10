import 'package:flutter/material.dart';
import 'package:super_tag_editor/tag_editor.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';

class ScheduleEventForm extends StatefulWidget {
  const ScheduleEventForm({Key? key}) : super(key: key);

  @override
  _ScheduleEventFormState createState() => _ScheduleEventFormState();
}

class _ScheduleEventFormState extends State<ScheduleEventForm> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  List<String> _hashtags = ['vrgaming', 'fun', 'metaverse'];
  List<String> _invitedCreators = ['Jessica Jones'];
  DateTime _eventDateTime = DateTime.now().add(Duration(days: 1));

  // Suggestions for hashtags and creators
  final List<String> _hashtagSuggestions = ['vr', 'gaming', 'tech', 'innovation', 'social', 'entertainment'];
  final List<String> _creatorSuggestions = ['John Doe', 'Jane Smith', 'Alex Johnson', 'Sam Wilson', 'Emily Brown'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onBackground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Schedule an event',
          style: TextStyle(color: Theme.of(context).colorScheme.onBackground, fontFamily: AppFonts.gilroyBold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Let's set up your future POV event!",
              style: TextStyle(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6), fontFamily: AppFonts.gilroyMedium),
            ),
            const SizedBox(height: 24),
            _buildTextField("What should we call your event ?", _titleController),
            const SizedBox(height: 16),
            _buildTextField("Give us a short description about your event", _descriptionController),
            const SizedBox(height: 16),
            _buildHashtagSection(),
            const SizedBox(height: 16),
            _buildInviteCreatorsSection(),
            const SizedBox(height: 16),
            _buildThumbnailUploader(),
            const SizedBox(height: 16),
            _buildDateTimePicker(),
            const SizedBox(height: 24),
            CustomBounceableButton(
              text: 'Continue',
              onTap: () {
                // Implement the event scheduling logic here
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: TextStyle(color: Theme.of(context).colorScheme.onBackground),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6)),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildHashtagSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add some Hashtags',
          style: TextStyle(color: Theme.of(context).colorScheme.onBackground, fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        TagEditor(
          length: _hashtags.length,
          delimiters: [',', ' '],
          hasAddButton: true,
          inputDecoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'Add hashtags...',
            hintStyle: TextStyle(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6)),
          ),
          onTagChanged: (newValue) {
            setState(() {
              _hashtags.add(newValue);
            });
          },
          tagBuilder: (context, index) => TagChip(
            index: index,
            label: _hashtags[index],
            onDeleted: _onDeleteHashtag,
          ),
          suggestionBuilder: (context, state, data, index, lenght, highlight, suggestionValid) => ListTile(
            key: ObjectKey(data),
            title: Text(data)
          ),
          findSuggestions: (String query) {
            if (query.isNotEmpty) {
              var lowercaseQuery = query.toLowerCase();
              return _hashtagSuggestions.where((tag) {
                return tag.toLowerCase().contains(lowercaseQuery);
              }).toList(growable: false)
                ..sort((a, b) => a.toLowerCase().indexOf(lowercaseQuery).compareTo(
                    b.toLowerCase().indexOf(lowercaseQuery)));
            }
            return [];
          },
        ),
      ],
    );
  }

  Widget _buildInviteCreatorsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Invite other POV creators',
          style: TextStyle(color: Theme.of(context).colorScheme.onBackground, fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        TagEditor(
          length: _invitedCreators.length,
          delimiters: [',', ' '],
          hasAddButton: true,
          inputDecoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'Invite creators...',
            hintStyle: TextStyle(color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6)),
          ),
          onTagChanged: (newValue) {
            setState(() {
              _invitedCreators.add(newValue);
            });
          },
          tagBuilder: (context, index) => TagChip(
            index: index,
            label: _invitedCreators[index],
            onDeleted: _onDeleteInvitedCreator,
          ),
          suggestionBuilder: (context, state, data, index, lenght, highlight, suggestionValid) => ListTile(
            key: ObjectKey(data),
            title: Text(data)
          ),
          findSuggestions: (String query) {
            if (query.isNotEmpty) {
              var lowercaseQuery = query.toLowerCase();
              return _creatorSuggestions.where((creator) {
                return creator.toLowerCase().contains(lowercaseQuery);
              }).toList(growable: false)
                ..sort((a, b) => a.toLowerCase().indexOf(lowercaseQuery).compareTo(
                    b.toLowerCase().indexOf(lowercaseQuery)));
            }
            return [];
          },
        ),
      ],
    );
  }

  Widget _buildThumbnailUploader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add a thumbnail!!!',
          style: TextStyle(color: Theme.of(context).colorScheme.onBackground, fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Icon(Icons.upload, color: Theme.of(context).colorScheme.onSurface, size: 32),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When does your event start?',
          style: TextStyle(color: Theme.of(context).colorScheme.onBackground, fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDateTime,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_eventDateTime.day}/${_eventDateTime.month}/${_eventDateTime.year} at ${_eventDateTime.hour}:${_eventDateTime.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(color: Theme.of(context).colorScheme.onBackground),
                ),
                Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.onBackground),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _onDeleteHashtag(index) {
    setState(() {
      _hashtags.removeAt(index);
    });
  }

  void _onDeleteInvitedCreator(index) {
    setState(() {
      _invitedCreators.removeAt(index);
    });
  }

  Future<void> _selectDateTime() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _eventDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_eventDateTime),
      );
      if (pickedTime != null) {
        setState(() {
          _eventDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }
}

class TagChip extends StatelessWidget {
  const TagChip({
    required this.label,
    required this.onDeleted,
    required this.index,
  });

  final String label;
  final ValueChanged<int> onDeleted;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8.0, bottom: 8.0),
      child: Chip(
        labelPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
        label: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        deleteIcon: Icon(
          Icons.close,
          size: 16,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        onDeleted: () {
          onDeleted(index);
        },
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
      ),
    );
  }
}