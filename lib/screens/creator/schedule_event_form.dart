import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/api/event_service.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:pov/widgets/hashtag/tag_chip.dart';
import 'package:provider/provider.dart';
import 'package:super_tag_editor/tag_editor.dart';
import 'package:pov/themes/app_fonts.dart';

class ScheduleEventForm extends StatefulWidget {
  const ScheduleEventForm({super.key});

  @override
  _ScheduleEventFormState createState() => _ScheduleEventFormState();
}

class _ScheduleEventFormState extends State<ScheduleEventForm> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final List<String> _hashtags = [];
  final List<String> _invitedCreators = [];
  DateTime _eventDateTime = DateTime.now().add(const Duration(days: 1));
  File? _thumbnailFile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onBackground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        toolbarHeight: 100,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Text(
              'Schedule an event',
              style: TextStyle(
                  color: colorScheme.onBackground,
                  fontFamily: AppFonts.gilroyBold),
            ),
            const SizedBox(height: 8),
            Text(
              "Let's set up your future POV event!",
              style: TextStyle(
                color: colorScheme.onBackground.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
                fontSize: theme.textTheme.bodyMedium?.fontSize,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTextField(
                "What should we call your event?", _titleController),
            const SizedBox(height: 16),
            _buildTextField(
                "Give us a short description", _descriptionController,
                multiline: true),
            const SizedBox(height: 16),
            _buildHashtagSection(),
            const SizedBox(height: 16),
            _buildInviteCreatorsSection(),
            const SizedBox(height: 16),
            _buildThumbnailUploader(),
            const SizedBox(height: 16),
            _buildDateTimePicker(),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 62,
              child: ElevatedButton(
                onPressed: () async {
                  if (_titleController.text.isEmpty ||
                      _descriptionController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Please fill in all required fields')),
                    );
                    return;
                  }

                  // Check if the event is at least an hour in the future
                  final now = DateTime.now();
                  final minimumEventTime = now.add(const Duration(hours: 1));
                  if (_eventDateTime.isBefore(minimumEventTime)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Event must be scheduled at least 1 hour in the future')),
                    );
                    return;
                  }

                  // Check if a thumbnail has been selected
                  if (_thumbnailFile == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content:
                              Text('Please select a thumbnail for your event')),
                    );
                    return;
                  }

                  final eventService = EventService(
                      Provider.of<APIIntegrationService>(context,
                          listen: false));
                  final result = await eventService.createEvent(
                    _titleController.text,
                    _descriptionController.text,
                    _hashtags,
                    _eventDateTime,
                    _thumbnailFile!.path,
                    _invitedCreators,
                  );

                  if (result['error'] == true) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(result['message'])),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Event scheduled successfully')),
                    );
                    Navigator.of(context).pop();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shadowColor: Colors.black.withOpacity(0.25),
                  elevation: 4,
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontFamily: 'GilroyBold',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {bool multiline = false}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          hintText: label,
          hintStyle: TextStyle(
            fontFamily: AppFonts.gilroyLight,
            color: colorScheme.onBackground.withOpacity(0.6),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: colorScheme.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        ),
        style: TextStyle(color: colorScheme.onBackground),
        maxLines: multiline ? null : 1,
        minLines: multiline ? 3 : 1,
        keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
      ),
    );
  }

  Widget _buildHashtagSection() {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add some Hashtags',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFamily: AppFonts.gilroyMedium,
              ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(8),
          child: TagEditor(
            length: _hashtags.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: colorScheme.surface,
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: _hashtags.isEmpty ? 'Add hashtags...' : '',
              hintStyle:
                  TextStyle(color: colorScheme.onBackground.withOpacity(0.6)),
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
            suggestionBuilder: (context, state, data, index, lenght, highlight,
                    suggestionValid) =>
                ListTile(
              key: ObjectKey(data),
              title: Text(data),
              onTap: () {
                setState(() {
                  _hashtags.add(data);
                });

                state.closeSuggestionBox();
                state.resetTextField();
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty) {
                final profileService =
                    Provider.of<ProfileService>(context, listen: false);
                return profileService.searchInterests(query).then((interests) {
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

  Widget _buildInviteCreatorsSection() {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Invite other POV creators',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFamily: AppFonts.gilroyMedium,
              ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.all(8),
          child: TagEditor(
            length: _invitedCreators.length,
            delimiters: const [',', ' '],
            hasAddButton: false,
            suggestionsBoxBackgroundColor: colorScheme.surface,
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: _invitedCreators.isEmpty ? 'Add creators...' : '',
              hintStyle:
                  TextStyle(color: colorScheme.onBackground.withOpacity(0.6)),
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
            suggestionBuilder: (context, state, data, index, lenght, highlight,
                    suggestionValid) =>
                ListTile(
              key: ObjectKey(data),
              title: Text(data),
              onTap: () {
                setState(() {
                  _invitedCreators.add(data);
                });

                state.closeSuggestionBox();
                state.resetTextField();
              },
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty) {
                final profileService =
                    Provider.of<ProfileService>(context, listen: false);
                return profileService.searchCreators(query).then((creators) {
                  return creators.map((creator) => creator.username).toList();
                });
              }

              return Future.value([]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildThumbnailUploader() {
    return UploadImageItem(
        label: 'Add a thumbnail',
        onImageSelected: (File? file, String? url) {
          setState(() {
            _thumbnailFile = file;
          });
        });
  }

  Widget _buildDateTimePicker() {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When does your event start?',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDateTime,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_eventDateTime.day}/${_eventDateTime.month}/${_eventDateTime.year} at ${_eventDateTime.hour}:${_eventDateTime.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(color: colorScheme.onBackground),
                ),
                Icon(Icons.calendar_today, color: colorScheme.onBackground),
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
      lastDate: DateTime.now().add(const Duration(days: 365)),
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
