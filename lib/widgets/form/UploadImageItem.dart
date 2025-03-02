import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class UploadImageItem extends StatefulWidget {
  final String label;
  final Function(File?, String?) onImageSelected;
  final String? defaultThumbnailUrl;
  final bool isDefaultThumbnailLocalFile;

  const UploadImageItem({
    super.key,
    required this.label,
    required this.onImageSelected,
    this.defaultThumbnailUrl,
    this.isDefaultThumbnailLocalFile = false,
  });

  @override
  _UploadImageItemState createState() => _UploadImageItemState();
}

class _UploadImageItemState extends State<UploadImageItem> {
  File? _selectedImage;
  String? _selectedThumbnailUrl;
  bool _isLocalFile = false;

  @override
  void initState() {
    super.initState();
    _selectedThumbnailUrl = widget.defaultThumbnailUrl;
    _isLocalFile = widget.isDefaultThumbnailLocalFile;
  }

  @override
  void didUpdateWidget(UploadImageItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.defaultThumbnailUrl != widget.defaultThumbnailUrl ||
        oldWidget.isDefaultThumbnailLocalFile != widget.isDefaultThumbnailLocalFile) {
      setState(() {
        _selectedThumbnailUrl = widget.defaultThumbnailUrl;
        _isLocalFile = widget.isDefaultThumbnailLocalFile;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: source);

      setState(() {
        if (pickedFile != null) {
          _selectedImage = File(pickedFile.path);
          _selectedThumbnailUrl = null;
          widget.onImageSelected(_selectedImage, null);
        } else {
          _selectedImage = null;
          _selectedThumbnailUrl = null;
          widget.onImageSelected(null, null);
        }
      });
    } catch (e) {
      print('Error picking image: $e');
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _selectedThumbnailUrl = null;
      widget.onImageSelected(null, null);
    });
  }

  void _useDefaultThumbnail() {
    setState(() {
      _selectedImage = null;
      _selectedThumbnailUrl = widget.defaultThumbnailUrl;
      widget.onImageSelected(null, _selectedThumbnailUrl);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.label,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _showImageSourceActionSheet(context),
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color:
                      (_selectedImage == null && _selectedThumbnailUrl == null)
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
              ),
              child: _selectedImage != null
                  ? Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                            width: MediaQuery.of(context).size.width - 32,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: _removeImage,
                            child: const Icon(
                              Icons.remove_circle,
                              color: Colors.red,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    )
                  : _selectedThumbnailUrl != null
                      ? Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: _isLocalFile
                                  ? Image.file(
                                      File(_selectedThumbnailUrl!),
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                      errorBuilder: (context, error, stackTrace) {
                                        print('Error loading image: $error');
                                        return Center(
                                          child: Text(
                                            'Error loading image',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .error,
                                                ),
                                          ),
                                        );
                                      },
                                    )
                                  : Image.network(
                                      _selectedThumbnailUrl!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                      errorBuilder: (context, error, stackTrace) {
                                        print('Error loading image: $error');
                                        return Center(
                                          child: Text(
                                            'Error loading image',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .error,
                                                ),
                                          ),
                                        );
                                      },
                                      loadingBuilder:
                                          (context, child, loadingProgress) {
                                        if (loadingProgress == null) return child;
                                        return Center(
                                          child: CircularProgressIndicator(
                                            value: loadingProgress
                                                        .expectedTotalBytes !=
                                                    null
                                                ? loadingProgress
                                                        .cumulativeBytesLoaded /
                                                    loadingProgress
                                                        .expectedTotalBytes!
                                                : null,
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: _removeImage,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.remove_circle,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Center(
                          child: Text(
                            'Tap to select an image',
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImageSourceActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Photo Library'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Camera'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            if (widget.defaultThumbnailUrl != null)
              ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Use Default Thumbnail'),
                onTap: () {
                  Navigator.of(context).pop();
                  _useDefaultThumbnail();
                },
              ),
          ],
        ),
      ),
    );
  }
}
