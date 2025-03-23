import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';

class UploadQueueBottomSheet extends StatelessWidget {
  final List<Vision> encodingVisions;

  const UploadQueueBottomSheet({
    super.key,
    required this.encodingVisions,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.2,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, controller) {
        return Consumer<VisionUploadQueueService>(
          builder: (context, uploadService, child) {
            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context).canvasColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildHandle(context),
                  Expanded(
                    child: uploadService.uploadQueue.isEmpty && 
                           uploadService.completedTasks.isEmpty &&
                           encodingVisions.isEmpty
                      ? Center(
                          child: Text(
                            'No current uploads',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        )
                      : ListView(
                          controller: controller,
                          children: [
                            const SizedBox(height: 8),
                            if (uploadService.uploadQueue.isNotEmpty) ...[
                              _buildSectionHeader(context, 'Upload Queue'),
                              ..._buildUploadQueueList(uploadService.uploadQueue, context),
                            ],
                            if (encodingVisions.isNotEmpty) ...[
                              _buildSectionHeader(context, 'Encoding'),
                              ..._buildEncodingList(encodingVisions, context),
                            ],
                            if (uploadService.completedTasks.isNotEmpty) ...[
                              _buildSectionHeader(context, 'Recently Uploaded'),
                              ..._buildCompletedUploadsList(uploadService.completedTasks, uploadService, context),
                            ],
                            const SizedBox(height: 16),
                          ],
                        ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHandle(BuildContext context) {
    return Container(
      width: 40,
      height: 5,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).dividerColor,
        borderRadius: BorderRadius.circular(2.5),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }

  List<Widget> _buildUploadQueueList(List<VisionUploadTask> tasks, BuildContext context) {
    return tasks.map((task) {
      return ListTile(
        leading: Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: SvgPicture.asset(
            'assets/icons/creator/create_vision_glasses.svg',
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(Theme.of(context).iconTheme.color!, BlendMode.srcIn),
          ),
        ),
        title: Text(task.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: AppFonts.gilroyMedium)), 
        subtitle: Text('${task.title.length > 20 ? '${task.title.substring(0, 20)}...' : task.title} • ${task.status.toString().split('.').last}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: AppFonts.gilroyLight)),
        trailing: CircularProgressIndicator(
          value: task.progress,
          strokeCap: StrokeCap.round,
        ),
      );
    }).toList();
  }

  List<Widget> _buildCompletedUploadsList(List<VisionUploadTask> tasks, VisionUploadQueueService uploadService, BuildContext context) {
    return tasks.reversed.map((task) {
      return ListTile(
        leading: Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: SvgPicture.asset(
            'assets/icons/creator/create_vision_glasses.svg',
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(Theme.of(context).iconTheme.color!, BlendMode.srcIn),
          ),
        ),
        title: Text(task.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: AppFonts.gilroyMedium)), 
        subtitle: Text(
          task.status == UploadTaskStatus.failed 
              ? '${task.title.length > 20 ? '${task.title.substring(0, 20)}...' : task.title} • Failed'
              : task.title.length > 20 ? '${task.title.substring(0, 20)}...' : task.title,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: AppFonts.gilroyLight)
        ),
        trailing: task.status == UploadTaskStatus.failed
            ? IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  // Call the retryUpload method on the service
                  uploadService.retryUpload(task.id);
                },
              )
            : null,
      );
    }).toList();
  }

  List<Widget> _buildEncodingList(List<Vision> visions, BuildContext context) {
    return visions.map((vision) {
      return ListTile(
        leading: Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: SvgPicture.asset(
            'assets/icons/creator/create_vision_glasses.svg',
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(Theme.of(context).iconTheme.color!, BlendMode.srcIn),
          ),
        ),
        title: Text(vision.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: AppFonts.gilroyMedium)), 
        subtitle: Text('${vision.title.length > 20 ? '${vision.title.substring(0, 20)}...' : vision.title} • Encoding', 
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: AppFonts.gilroyLight)),
      );
    }).toList();
  }
}