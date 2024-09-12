import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:pov/widgets/hashtag/HashtagSection.dart';
import 'package:provider/provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class VisionUploadForm extends StatefulWidget {
  final String? videoPath;
  final String? thumbnailUrl;
  final bool isGoogleDrive;
  final List<StoryNode>? storyNodes;
  final String? googleDriveFileId;

  const VisionUploadForm({
    super.key,
    this.videoPath,
    this.thumbnailUrl,
    this.isGoogleDrive = false,
    this.storyNodes,
    this.googleDriveFileId,
  });

  @override
  _VisionUploadFormState createState() => _VisionUploadFormState();
}

class _VisionUploadFormState extends State<VisionUploadForm> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final List<String> _hashtags = [];
  
  String _selectedAspectRatio = '16:9';
  String _selectedStereoMapping = 'Normal';
  String _selectedVideoStyle = 'Fit';
  File? _thumbnail;
  String? _thumbnailUrl;
  DateTime _eventDateTime = DateTime.now();
  String _postTime = 'Immediately';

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
        toolbarHeight: 100,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Text(
              'Upload a Vision',
              style: TextStyle(color: Theme.of(context).colorScheme.onBackground, fontFamily: AppFonts.gilroyBold),
            ),
            const SizedBox(height: 8),
            Text(
              "Let's get creative!",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium,
                fontSize: Theme.of(context).textTheme.bodyLarge?.fontSize,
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
            color: Theme.of(context).colorScheme.onBackground,
            fontFamily: AppFonts.gilroyMedium
          ),
            ),
            const SizedBox(height: 8),
            _buildTextField("What should we call your Vision ?", _titleController),
            const SizedBox(height: 16),
            Text(
          'Description',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onBackground,
            fontFamily: AppFonts.gilroyMedium
          ),
            ),
            const SizedBox(height: 8),
            _buildTextField("Give us a short description about your Vision", _descriptionController, multiline: true),
            const SizedBox(height: 16),
            _buildHashtagSection(),
            const SizedBox(height: 16),
            if (widget.videoPath != null) _buildVideoPreview(),
            if (widget.storyNodes != null) _buildPreviewInteractiveStory(),
            const SizedBox(height: 16),
            _buildAspectRatioSelector(),
            const SizedBox(height: 16),
            _buildStereoMappingSelector(),
            const SizedBox(height: 16),
            _buildVideoStyleSelector(),
            const SizedBox(height: 16),
            UploadImageItem(
              label: 'Thumbnail',
              onImageSelected: (File? image, String? thumbnailUrl) {
                setState(() {
                  if (image != null) {
                    _thumbnail = image;
                  } else if (thumbnailUrl != null) {
                    _thumbnailUrl = thumbnailUrl;
                  }
                });
              },
              defaultThumbnailUrl: widget.thumbnailUrl,
            ),
            const SizedBox(height: 16),
            _buildPostTimeSelector(),
            if (_postTime == 'Schedule')
              Column(
                children: [
                  const SizedBox(height: 16),
                  _buildDateTimePicker(),
                ],
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 62,
              child: ElevatedButton(
                onPressed: () async {
                  final task = VisionUploadTask(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    videoFile: widget.videoPath != null ? File(widget.videoPath!) : null,
                    thumbnailFile: _thumbnail,
                    title: _titleController.text,
                    description: _descriptionController.text,
                    hashtags: _hashtags,
                    isLive: false,
                    isHighlight: _selectedVideoStyle == 'Highlight',
                    storyNodes: widget.storyNodes,
                  );

                  final visionUploadQueueService = Provider.of<VisionUploadQueueService>(context, listen: false);
                  await visionUploadQueueService.addToQueue(task);

                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('Vision Upload'),
                        content: const Text('Your vision has been added to the upload queue.'),
                        actions: [
                          TextButton(
                            child: const Text('OK'),
                            onPressed: () {
                              Navigator.of(context).pop(); // Close the dialog
                              Navigator.of(context).pop(); // Go back to previous screen
                              Navigator.of(context).pop(); // Go back to previous screen
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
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

  Widget _buildTextField(String label, TextEditingController controller, {bool multiline = false}) {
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
            color: Theme.of(context).colorScheme.onBackground.withOpacity(0.45),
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
            color: Theme.of(context).colorScheme.onBackground,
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
            setState(() {
              _hashtags.add(newValue);
            });
          },
          profileProvider: Provider.of<ProfileProvider>(context, listen: false),
        ),
      ],
    );
  }

  Widget _buildVideoPreview() {
    if (widget.thumbnailUrl != null) {
      return _buildPreviewContent(widget.thumbnailUrl!);
    } else {
      return FutureBuilder<String?>(
        future: _generateThumbnail(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            final thumbnailPath = snapshot.data ?? widget.videoPath!;
            return _buildPreviewContent(thumbnailPath);
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      );
    }
  }

  Widget _buildPreviewInteractiveStory() {
    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Interactive Story Preview:',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyMedium,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.storyNodes != null && widget.storyNodes!.isNotEmpty)
            FutureBuilder<String?>(
              future: _generateThumbnailFromVideo(widget.storyNodes![0].videoUrl),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  final thumbnailPath = snapshot.data;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: thumbnailPath != null
                              ? Image.file(
                                  File(thumbnailPath),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                )
                              : Container(
                                  color: Colors.grey,
                                  child: const Center(
                                    child: Text('No thumbnail available'),
                                  ),
                                ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => InteractiveVisionStoryPage(
                                storyNodes: widget.storyNodes!,
                                aspectRatio: _selectedAspectRatio,
                                stereoMapping: _selectedStereoMapping,
                                videoStyle: _selectedVideoStyle,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ),
                    ],
                  );
                } else {
                  return const Center(child: CircularProgressIndicator());
                }
              },
            )
          else
            Text(
              'No interactive story nodes available.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
                fontFamily: AppFonts.gilroyRegular,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }

  Future<String?> _generateThumbnailFromVideo(String? videoUrl) async {
    if (videoUrl == null) return null;
    
    try {
      final thumbnail = await VideoThumbnail.thumbnailFile(
        video: videoUrl,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 512,
        quality: 75,
      );
      return thumbnail;
    } catch (e) {
      print('Error generating thumbnail: $e');
      return null;
    }
  }

  Widget _buildPreviewContent(String imagePath) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: double.infinity,
          height: 256,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: widget.thumbnailUrl != null
                    ? Image.network(
                        imagePath,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      )
                    : Image.file(
                        File(imagePath),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
              ),
              GestureDetector(
                onTap: () {
                  // Add video playback functionality here
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<String?> _generateThumbnail() async {
    if (_thumbnail != null) return _thumbnail!.path;
    if (widget.videoPath == null) return null;

    final thumbnailPath = await VideoThumbnail.thumbnailFile(
      video: widget.videoPath!,
      imageFormat: ImageFormat.JPEG,
      maxHeight: 256,
      quality: 75,
    );

    if (thumbnailPath != null) {
      setState(() {
        _thumbnail = File(thumbnailPath);
      });
    }

    return thumbnailPath;
  }

  Widget _buildAspectRatioSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aspect Ratio',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onBackground,
            fontFamily: AppFonts.gilroyMedium
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['16:9', 'VR180', 'VR360']
              .map((ratio) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () => setState(() => _selectedAspectRatio = ratio),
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
                        child: Text(ratio),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildStereoMappingSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stereo Mapping',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onBackground,
            fontFamily: AppFonts.gilroyMedium
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Normal', 'Side By Side', 'Top Bottom']
              .map((mapping) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () => setState(() => _selectedStereoMapping = mapping),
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
                        child: Center(
                          child: Text(
                            mapping,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildVideoStyleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Preferred Video Style',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Fill', 'Fit']
              .map((style) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () => setState(() => _selectedVideoStyle = style),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedVideoStyle == style
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: _selectedVideoStyle == style
                                  ? Colors.transparent
                                  : Colors.white,
                              width: 1,
                            ),
                          ),
                          minimumSize: const Size(0, 64),
                        ),
                        child: Center(
                          child: Text(
                            style,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildPOVPreview() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'POV Preview:',
            style: TextStyle(
                color: Theme.of(context).colorScheme.onBackground,
                fontFamily: AppFonts.gilroyMedium),
          ),
          const SizedBox(height: 8),
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: const DecorationImage(
                image: AssetImage('assets/images/studio_preview.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Studio Time',
            style: TextStyle(
                color: Theme.of(context).colorScheme.onBackground,
                fontFamily: AppFonts.gilroyBold),
          ),
          Text(
            '384 views • 15 min ago',
            style: TextStyle(
                color:
                    Theme.of(context).colorScheme.onBackground.withOpacity(0.6),
                fontFamily: AppFonts.gilroyMedium),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const CircleAvatar(
                backgroundImage: AssetImage('assets/images/profile_pic.jpg'),
                radius: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Mothuso Malunga',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onBackground,
                    fontFamily: AppFonts.gilroyMedium),
              ),
              const SizedBox(width: 4),
              Icon(Icons.verified,
                  color: Theme.of(context).colorScheme.primary, size: 16),
            ],
          ),
        ],
      ),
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
        initialTime: _eventDateTime != null
            ? TimeOfDay.fromDateTime(_eventDateTime!)
            : TimeOfDay.now(),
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

  Widget _buildPostTimeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When should we post your Vision ?',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonFormField<String>(
            value: _postTime,
            icon: Icon(Icons.arrow_drop_down,
                color: Theme.of(context).colorScheme.onBackground),
            iconSize: 24,
            elevation: 16,
            style: TextStyle(color: Theme.of(context).colorScheme.onBackground),
            decoration: const InputDecoration(
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: InputBorder.none,
            ),
            onChanged: (String? newValue) {
              setState(() {
                _postTime = newValue!;
              });
            },
            items: <String>['Immediately', 'Schedule']
                .map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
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
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDateTime,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_eventDateTime?.day}/${_eventDateTime?.month}/${_eventDateTime?.year} at ${_eventDateTime?.hour}:${_eventDateTime?.minute.toString().padLeft(2, '0')}',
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
}
