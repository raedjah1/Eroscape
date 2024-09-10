import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pov/screens/creator/schedule_event_form.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:provider/provider.dart';
import 'package:super_tag_editor/tag_editor.dart';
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

  final List<String> _hashtags = ['vrgaming', 'fun', 'metaverse'];
  String _selectedAspectRatio = '16:9';
  String _selectedStereoMapping = 'Normal';
  String _selectedVideoStyle = 'Fit';
  bool _supportsVR = false;
  String _postTime = 'Immediately';
  File? _thumbnail;
  String? _thumbnailUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).colorScheme.onBackground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Upload a Vision',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyBold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                "Let's get creative!",
                style: TextStyle(
                    color: Colors.white,
                    fontSize:
                        Theme.of(context).textTheme.headlineSmall?.fontSize,
                    fontWeight:
                        Theme.of(context).textTheme.headlineSmall?.fontWeight,
                    fontFamily: AppFonts.gilroyRegular),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "What should we call your Vision ?",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: AppFonts.gilroyMedium),
            ),
            _buildTextField("Title", _titleController),
            const SizedBox(height: 16),
            Text(
              "Give us a short description about your Vision",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: AppFonts.gilroyMedium),
            ),
            _buildTextField("Description", _descriptionController),
            const SizedBox(height: 16),
            _buildHashtagSection(),
            const SizedBox(height: 16),
            Text(
              "Video Preview",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: AppFonts.gilroyMedium),
            ),
            const SizedBox(height: 16),
            if (widget.videoPath != null) _buildVideoPreview(),
            // if (widget.storyNodes != null) _buildStoryNodesPreview(),
            const SizedBox(height: 16),
            _buildAspectRatioSelector(),
            const SizedBox(height: 16),
            _buildStereoMappingSelector(),
            const SizedBox(height: 16),
            _buildVideoStyleSelector(),
            const SizedBox(height: 24),
            _buildVRSupportSelector(),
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
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 62,
              child: ElevatedButton(
                onPressed: () async {
                  final task = VisionUploadTask(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    videoFile: widget.videoPath != null
                        ? File(widget.videoPath!)
                        : null,
                    thumbnailFile: _thumbnail,
                    title: _titleController.text,
                    description: _descriptionController.text,
                    hashtags: _hashtags,
                    isLive: false,
                    isHighlight: _selectedVideoStyle == 'Highlight',
                    storyNodes: widget.storyNodes,
                  );

                  final visionUploadQueueService =
                      Provider.of<VisionUploadQueueService>(context,
                          listen: false);
                  await visionUploadQueueService.addToQueue(task);

                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('Vision Upload'),
                        content: const Text(
                            'Your vision has been added to the upload queue.'),
                        actions: [
                          TextButton(
                            child: const Text('OK'),
                            onPressed: () {
                              Navigator.of(context).pop(); // Close the dialog
                              Navigator.of(context)
                                  .pop(); // Go back to previous screen
                              Navigator.of(context)
                                  .pop(); // Go back to previous screen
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
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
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
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: label,
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onBackground.withOpacity(0.45),
          ),
        ),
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
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TagEditor(
            length: _hashtags.length,
            delimiters: [',', ' '],
            hasAddButton: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              FocusScope.of(context).unfocus();
            },
            inputDecoration: InputDecoration(
              border: InputBorder.none,
              hintText: '',
              hintStyle: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onBackground
                      .withOpacity(0.6)),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            suggestionsBoxBackgroundColor:
                Theme.of(context).colorScheme.surface,
            onTagChanged: (newValue) {
              setState(() {
                _hashtags.add(newValue);
              });
            },
            suggestionBuilder: (context, state, data, index, length, highlight,
                    suggestionValid) =>
                ListTile(
              key: ObjectKey(data),
              title: Text(
                data.toString(),
                style: TextStyle(color: Colors.green),
              ),
            ),
            findSuggestions: (String query) {
              if (query.isNotEmpty) {
                var lowercaseQuery = query.toLowerCase();
                final fakeSuggestions = [
                  '#travel',
                  '#adventure',
                  '#photography',
                  '#nature',
                  '#food',
                  '#fashion',
                  '#fitness',
                  '#art',
                  '#music',
                  '#technology'
                ];

                return fakeSuggestions;

                return fakeSuggestions.where((tag) {
                  return tag.toLowerCase().contains(lowercaseQuery);
                }).toList(growable: false)
                  ..sort((a, b) => a
                      .toLowerCase()
                      .indexOf(lowercaseQuery)
                      .compareTo(b.toLowerCase().indexOf(lowercaseQuery)));
              }
              return [];
            },
            tagBuilder: (BuildContext context, int index) {
              return TagChip(
                label: _hashtags[index],
                onDeleted: (int index) {
                  setState(() {
                    _hashtags.removeAt(index);
                  });
                },
                index: index,
              );
            },
          ),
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

    print("Video Path");
    print(widget.videoPath);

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
  // Widget _buildVideoPreview() {
  // SvgPicture.asset(
  //   'assets/images/video_preview_phone.svg',
  //   width: MediaQuery.of(context).size.width * 0.8,
  //   fit: BoxFit.contain,
  // ),
  //   return VisionCard(
  //     vision: Vision(
  //       pk: 0,
  //       title: _titleController.text.isNotEmpty
  //           ? _titleController.text
  //           : 'Preview',
  //       description: _descriptionController.text,
  //       url: widget.videoPath!,
  //       thumbnail: _thumbnail?.path ?? widget.videoPath!,
  //       live: false,
  //       createdAt: DateTime.now(),
  //       views: 0,
  //       creator: Provider.of<ProfileProvider>(context, listen: false).creator,
  //     ),
  //     onPressed: () {
  //       // Add any onPressed functionality here if needed
  //     },
  //   );
  // }

  Widget _buildAspectRatioSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aspect Ratio',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['16:9', 'VR180', 'VR360']
              .map((ratio) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => _selectedAspectRatio = ratio),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedAspectRatio == ratio
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          ratio,
                          style: TextStyle(
                            fontFamily: AppFonts.gilroyBold,
                            fontSize:
                                Theme.of(context).textTheme.bodySmall?.fontSize,
                            color: Theme.of(context).textTheme.bodySmall?.color,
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

  Widget _buildStereoMappingSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stereo Mapping',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Normal', 'Side By Side', 'Top Bottom']
              .map((mapping) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () => setState(() => _selectedStereoMapping =
                            mapping.toLowerCase().replaceAll(' ', '')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedStereoMapping ==
                                  mapping.toLowerCase().replaceAll(' ', '')
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          mapping,
                          style: TextStyle(
                            fontFamily: AppFonts.gilroyBold,
                            fontSize:
                                Theme.of(context).textTheme.bodySmall?.fontSize,
                            color: Theme.of(context).textTheme.bodySmall?.color,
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
                        onPressed: () =>
                            setState(() => _selectedVideoStyle = style),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedVideoStyle == style
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(style),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildVRSupportSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Does your POV support VR?',
          style: TextStyle(
              color: Theme.of(context).colorScheme.onBackground,
              fontFamily: AppFonts.gilroyMedium),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Yes', 'No']
              .map((option) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => _supportsVR = option == 'Yes'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (_supportsVR && option == 'Yes') ||
                                  (!_supportsVR && option == 'No')
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(option),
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
                  EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: InputBorder.none,
            ),
            onChanged: (String? newValue) {
              setState(() {
                _postTime = newValue!;
              });
            },
            items: <String>['Immediately', 'In 1 hour', 'Tomorrow', 'Next week']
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
}
