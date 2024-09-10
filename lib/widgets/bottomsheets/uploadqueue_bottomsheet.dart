import 'package:flutter/material.dart';
import 'package:pov/services/vision_upload_queue_service.dart';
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
              child: Column(
                children: [
                  _buildHandle(context),
                  Expanded(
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
                            if (uploadService.uploadQueue.isNotEmpty) ...[
                              _buildSectionHeader(context, 'Upload Queue'),
                              ..._buildUploadQueueList(uploadService),
                            ],
                            if (uploadService.completedTasks.isNotEmpty) ...[
                              _buildSectionHeader(context, 'Completed Uploads'),
                              ..._buildCompletedUploadsList(uploadService, context),
                            ],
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
      margin: EdgeInsets.symmetric(vertical: 8),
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

  List<Widget> _buildUploadQueueList(VisionUploadQueueService uploadService) {
    return uploadService.uploadQueue.map((task) {
      return ListTile(
        title: Text(task.title),
        subtitle: Text('Status: ${task.status.toString().split('.').last}'),
        trailing: CircularProgressIndicator(value: task.progress),
      );
    }).toList();
  }

  List<Widget> _buildCompletedUploadsList(VisionUploadQueueService uploadService, BuildContext context) {
    return uploadService.completedTasks.map((task) {
      return ListTile(
        title: Text(task.title),
        subtitle: Text('Status: ${task.status.toString().split('.').last}'),
        trailing: task.status == UploadTaskStatus.failed
            ? IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => uploadService.retryUpload(task.id),
              )
            : null,
      );
    }).toList();
  }
}