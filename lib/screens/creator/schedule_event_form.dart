import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/api/event_service.dart';
import 'package:pov/services/api/profile_service.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:pov/widgets/hashtag/HashtagSection.dart';
import 'package:provider/provider.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/creator/creator_povs_screen.dart';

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
  bool _isLoading = false;
  String _selectedCameraType = 'phone';
  String _selectedQuality = '4k';
  String _selectedStereoMapping = 'normal';
  String _selectedAspectRatio = '16:9';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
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
                  color: colorScheme.onSurface,
                  fontFamily: AppFonts.gilroyBold),
            ),
            const SizedBox(height: 8),
            Text(
              "Let's set up your future POV event!",
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
                fontSize: theme.textTheme.bodyLarge?.fontSize,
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
            Text(
              'Title',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium
              ),
            ),
            const SizedBox(height: 8),
            _buildTextField("What should we call your event?", _titleController),
            const SizedBox(height: 16),
            Text(
              'Description',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontFamily: AppFonts.gilroyMedium
              ),
            ),
            const SizedBox(height: 8),
            _buildTextField("Give us a short description", _descriptionController, multiline: true),
            const SizedBox(height: 16),
            _buildHashtagSection(),
            // const SizedBox(height: 16),
            // _buildInviteCreatorsSection(),
            const SizedBox(height: 16),
            UploadImageItem(
              label: 'Add a thumbnail',
              onImageSelected: (File? file, String? url) {
                setState(() {
                  _thumbnailFile = file;
                });
              }
            ),
            const SizedBox(height: 16),
            _buildStreamSettingsSection(),
            const SizedBox(height: 16),
            _buildDateTimePicker(),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 62,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () async {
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

                  setState(() {
                    _isLoading = true;
                  });

                  try {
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
                      _selectedCameraType,
                      _selectedQuality,
                      _selectedStereoMapping,
                      _selectedAspectRatio,
                    );

                    if (!mounted) return;

                    setState(() {
                      _isLoading = false;
                    });

                    if (result['error'] == true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(result['message'])),
                      );
                    } else {
                      // Show a brief success toast instead of dialog
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Event scheduled successfully for ${_eventDateTime.day}/${_eventDateTime.month}/${_eventDateTime.year}'),
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                      
                      // Navigate to Creator Main Screen with My POVs tab (index 2) selected
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (context) => const CreatorMainScreen(),
                          settings: const RouteSettings(arguments: {'initialTabIndex': 2}),
                        ),
                        (route) => false, // Remove all previous screens
                      );
                    }
                  } catch (e) {
                    setState(() {
                      _isLoading = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: ${e.toString()}')),
                    );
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
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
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
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: label,
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.45),
          ),
        ),
        maxLines: multiline ? null : 1,
        minLines: multiline ? 3 : 1,
      ),
    );
  }

  Widget _buildHashtagSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add some Hashtags',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium
          ),
        ),
        const SizedBox(height: 8),
        HashtagSection(
          onDelete: (int index) {
            setState(() {
              _hashtags.removeAt(index);
            });
          },
          onChange: (String newValue) {
            if (!_hashtags.contains(newValue)) {
              setState(() {
                _hashtags.add(newValue);
              });
            }
          },
          profileProvider: Provider.of<ProfileProvider>(context, listen: false),
          initialHashtags: _hashtags,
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
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium
          ),
        ),
        const SizedBox(height: 8),
        HashtagSection(
          onDelete: (int index) {
            setState(() {
              _invitedCreators.removeAt(index);
            });
          },
          onChange: (String newValue) {
            if (!_invitedCreators.contains(newValue)) {
              setState(() {
                _invitedCreators.add(newValue);
              });
            }
          },
          profileProvider: Provider.of<ProfileProvider>(context, listen: false),
          initialHashtags: _invitedCreators,
          searchType: 'creators',
        ),
      ],
    );
  }

  Widget _buildStreamSettingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stream Settings',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Camera Type',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['phone', 'external']
              .map((type) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedCameraType = type;
                            if (type == 'phone') {
                              // Reset to default values for phone camera
                              _selectedQuality = '4k';
                              _selectedStereoMapping = 'normal';
                              _selectedAspectRatio = '16:9';
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedCameraType == type
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: _selectedCameraType == type
                                  ? Colors.transparent
                                  : Colors.white,
                              width: 1,
                            ),
                          ),
                          minimumSize: const Size(0, 64),
                        ),
                        child: Text(type[0].toUpperCase() + type.substring(1)),
                      ),
                    ),
                  ))
              .toList(),
        ),
        if (_selectedCameraType == 'external') ...[
          const SizedBox(height: 16),
          Text(
            'Resolution',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['1080p', '4k', '8k']
                .map((quality) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() => _selectedQuality = quality);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedQuality == quality
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: _selectedQuality == quality
                                    ? Colors.transparent
                                    : Colors.white,
                                width: 1,
                              ),
                            ),
                            minimumSize: const Size(0, 64),
                          ),
                          child: Text(quality.toUpperCase()),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Stereo Mapping',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['normal', 'sidebyside', 'topbottom']
                .map((mapping) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() => _selectedStereoMapping = mapping);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedStereoMapping == mapping
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: _selectedStereoMapping == mapping
                                    ? Colors.transparent
                                    : Colors.white,
                                width: 1,
                              ),
                            ),
                            minimumSize: const Size(0, 64),
                          ),
                          child: Text(_formatMappingText(mapping)),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Aspect Ratio',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontFamily: AppFonts.gilroyMedium,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['16:9', '4:3', 'VR180', 'VR360']
                .map((ratio) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() => _selectedAspectRatio = ratio);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedAspectRatio == ratio
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: _selectedAspectRatio == ratio
                                    ? Colors.transparent
                                    : Colors.white,
                                width: 1,
                              ),
                            ),
                            minimumSize: const Size(0, 64),
                          ),
                          child: Text(ratio == '16:9' ? 'Flat' : ratio),
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }

  String _formatMappingText(String mapping) {
    switch (mapping) {
      case 'sidebyside':
        return 'Side By Side';
      case 'topbottom':
        return 'Top Bottom';
      default:
        return mapping[0].toUpperCase() + mapping.substring(1);
    }
  }

  Widget _buildDateTimePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When does your event start?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: AppFonts.gilroyMedium
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDateTime,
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
                  '${_eventDateTime.day}/${_eventDateTime.month}/${_eventDateTime.year} at ${_eventDateTime.hour}:${_eventDateTime.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.white),
                ),
                const Icon(Icons.calendar_today, color: Colors.white),
              ],
            ),
          ),
        ),
      ],
    );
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
