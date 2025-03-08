import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:pov/models/draft_vision.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/screens/creator/vision_upload_form.dart';

class DraftsBottomSheet extends StatelessWidget {
  const DraftsBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            'Drafts',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 20,
              fontFamily: AppFonts.gilroyBold,
            ),
          ),
          const SizedBox(height: 16),
          Flexible(
            child: ValueListenableBuilder<Box<DraftVision>>(
              valueListenable: Hive.box<DraftVision>('draft_visions').listenable(),
              builder: (context, box, _) {
                final drafts = box.values.toList();
                print('Drafts count: ${drafts.length}');
                print('Drafts: ${drafts.map((draft) => draft.toJson()).join(', ')}');
                if (drafts.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.video_file_outlined,
                          size: 48,
                          color: colorScheme.onSurface.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No drafts yet',
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 16,
                            fontFamily: AppFonts.gilroyMedium,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: drafts.length,
                  itemBuilder: (context, index) {
                    final draft = drafts[index];
                    return _buildDraftItem(context, draft);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraftItem(BuildContext context, DraftVision draft) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: draft.thumbnailPath.isNotEmpty
              ? Image.file(
                  File(draft.thumbnailPath),
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 60,
                    height: 60,
                    color: colorScheme.primary.withOpacity(0.1),
                    child: Icon(
                      Icons.video_library,
                      color: colorScheme.primary,
                    ),
                  ),
                )
              : Container(
                  width: 60,
                  height: 60,
                  color: colorScheme.primary.withOpacity(0.1),
                  child: Icon(
                    Icons.video_library,
                    color: colorScheme.primary,
                  ),
                ),
        ),
        title: Text(
          draft.title.isEmpty ? 'Untitled Draft' : draft.title,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
          ),
        ),
        subtitle: Text(
          'Created ${_formatDate(draft.createdAt)}',
          style: TextStyle(
            color: colorScheme.onSurface.withOpacity(0.6),
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: colorScheme.primary),
              onPressed: () {
                Navigator.pop(context); // Close bottom sheet
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => VisionUploadForm(
                      videoPath: draft.videoPath,
                      thumbnailUrl: draft.thumbnailPath,
                      isGoogleDrive: draft.isGoogleDrive,
                      googleDriveFileId: draft.googleDriveFileId,
                      storyNodes: draft.storyNodes,
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: colorScheme.error),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Draft'),
                    content: const Text('Are you sure you want to delete this draft?'),
                    actions: [
                      TextButton(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.pop(context),
                      ),
                      TextButton(
                        child: Text(
                          'Delete',
                          style: TextStyle(color: colorScheme.error),
                        ),
                        onPressed: () async {
                          await draft.delete();
                          Navigator.pop(context); // Close dialog
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} minutes ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
} 