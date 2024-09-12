import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:provider/provider.dart';

class UploadQueueBottomSheet extends StatelessWidget {
  const UploadQueueBottomSheet({super.key});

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
                    // child: ListView(
                    //   controller: controller,
                    //   children: [
                    //     const SizedBox(height: 8),
                    //     _buildSectionHeader(context, 'Upload Queue'),
                    //     ..._buildUploadQueueList([
                    //       VisionUploadTask(
                    //         id: '1',
                    //         title: 'Test Upload 1',
                    //         description: 'Test description',
                    //         hashtags: ['test'],
                    //         status: UploadTaskStatus.uploading,
                    //         progress: 0.3,
                    //       ),
                    //       VisionUploadTask(
                    //         id: '2',
                    //         title: 'Test Upload 2',
                    //         description: 'Another test',
                    //         hashtags: ['test2'],
                    //         status: UploadTaskStatus.queued,
                    //         progress: 0.0,
                    //       ),
                    //     ], context),
                    //     _buildSectionHeader(context, 'Completed Uploads'),
                    //     ..._buildCompletedUploadsList([
                    //       VisionUploadTask(
                    //         id: '3',
                    //         title: 'Completed Upload',
                    //         description: 'This one is done',
                    //         hashtags: ['completed'],
                    //         status: UploadTaskStatus.completed,
                    //         progress: 1.0,
                    //       ),
                    //       VisionUploadTask(
                    //         id: '4',
                    //         title: 'Failed Upload',
                    //         description: 'This one failed',
                    //         hashtags: ['failed'],
                    //         status: UploadTaskStatus.failed,
                    //         progress: 0.5,
                    //       ),
                    //     ], uploadService, context),
                    //     const SizedBox(height: 16),
                    //   ],
                    // ),
                    child: uploadService.uploadQueue.isEmpty && uploadService.completedTasks.isEmpty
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
                            if (uploadService.completedTasks.isNotEmpty) ...[
                              _buildSectionHeader(context, 'Completed Uploads'),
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
}