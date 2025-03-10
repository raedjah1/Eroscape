import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class UploadImageItem extends StatefulWidget {
  final String label;
  final Function(File?, String?) onImageSelected;
  final String? defaultThumbnailUrl;
  final bool isDefaultThumbnailLocalFile;
  final bool isBanner;

  const UploadImageItem({
    super.key,
    required this.label,
    required this.onImageSelected,
    this.defaultThumbnailUrl,
    this.isDefaultThumbnailLocalFile = false,
    this.isBanner = false,
  });

  @override
  _UploadImageItemState createState() => _UploadImageItemState();
}

class _UploadImageItemState extends State<UploadImageItem> {
  File? _selectedImage;
  String? _selectedThumbnailUrl;
  bool _isLocalFile = false;
  bool _isLoading = false;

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

  Future<File?> _compressImage(File file) async {
    try {
      final fileExt = path.extension(file.path).toLowerCase();
      
      final tempDir = await getTemporaryDirectory();
      final targetPath = path.join(tempDir.path, 
          'compressed_${DateTime.now().millisecondsSinceEpoch}$fileExt');
      
      int quality = widget.isBanner ? 60 : 80;
      int minWidth = widget.isBanner ? 800 : 1000;
      int minHeight = widget.isBanner ? 400 : 1000;
      
      final fileSize = await file.length();
      final fileSizeInMB = fileSize / (1024 * 1024);
      
      if (fileSizeInMB > 4.0) {
        quality = widget.isBanner ? 40 : 60;
        minWidth = widget.isBanner ? 600 : 800;
        minHeight = widget.isBanner ? 300 : 800;
      } else if (fileSizeInMB > 2.0) {
        quality = widget.isBanner ? 50 : 70;
        minWidth = widget.isBanner ? 700 : 900;
        minHeight = widget.isBanner ? 350 : 900;
      }
      
      print('Compressing image: Original size: ${fileSizeInMB.toStringAsFixed(2)} MB');
      
      final result = await FlutterImageCompress.compressAndGetFile(
        file.path,
        targetPath,
        quality: quality,
        minWidth: minWidth,
        minHeight: minHeight,
      );
      
      if (result != null) {
        final compressedSize = await result.length();
        final compressedSizeInMB = compressedSize / (1024 * 1024);
        print('Compressed size: ${compressedSizeInMB.toStringAsFixed(2)} MB');
        
        return File(result.path);
      }
      return null;
    } catch (e) {
      print('Error compressing image: $e');
      return null;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: widget.isBanner ? 800 : 1200,
        maxHeight: widget.isBanner ? 400 : 1200,
        imageQuality: widget.isBanner ? 70 : 85,
      );

      if (pickedFile != null) {
        File imageFile = File(pickedFile.path);
        
        // Check file size
        final int fileSize = await imageFile.length();
        final double fileSizeInMB = fileSize / (1024 * 1024);
        
        if (fileSizeInMB > 1.0) {
          // Comment out non-critical compression message
          // ScaffoldMessenger.of(context).showSnackBar(
          //   SnackBar(
          //     content: Text('Image is ${fileSizeInMB.toStringAsFixed(1)} MB. Compressing...'),
          //     backgroundColor: Colors.orange,
          //     duration: Duration(seconds: 2),
          //   )
          // );
          
          final File? compressedFile = await _compressImage(imageFile);
          
          if (compressedFile != null) {
            imageFile = compressedFile;
          } else {
            // Comment out non-critical compression failure message
            // ScaffoldMessenger.of(context).showSnackBar(
            //   SnackBar(
            //     content: Text('Image compression failed. Using original file...'),
            //     backgroundColor: Colors.orange,
            //     duration: Duration(seconds: 2),
            //   )
            // );
          }
        }
        
        setState(() {
          _selectedImage = imageFile;
          _selectedThumbnailUrl = null;
        });
        
        widget.onImageSelected(_selectedImage, null);
      } else {
        setState(() {
          _selectedImage = null;
          _selectedThumbnailUrl = null;
        });
        widget.onImageSelected(null, null);
      }
    } catch (e) {
      print('Error picking image: $e');
      // Keep error message as it's important for user feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting image: $e'),
          backgroundColor: Colors.red,
        )
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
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
            onTap: _isLoading ? null : () => _showImageSourceActionSheet(context),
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
              child: Stack(
                children: [
                  if (_selectedImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(
                        _selectedImage!,
                        fit: BoxFit.cover,
                        width: MediaQuery.of(context).size.width - 32,
                      ),
                    )
                  else if (_selectedThumbnailUrl != null)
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
                    )
                  else
                    Center(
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
                    
                  if (_isLoading)
                    Container(
                      color: Colors.black.withOpacity(0.5),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    
                  if ((_selectedImage != null || _selectedThumbnailUrl != null) && !_isLoading)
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
