import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

class GoogleDrivePicker {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      drive.DriveApi.driveReadonlyScope,
    ],
  );

  static Future<Map<String, String>?> pickFileAndGetDownloadUrl(BuildContext context) async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) return null;

      final GoogleSignInAuthentication auth = await account.authentication;
      final AuthClient authClient = authenticatedClient(
        http.Client(),
        AccessCredentials(
          AccessToken('Bearer', auth.accessToken!, DateTime.now().toUtc().add(const Duration(seconds: 3600))),
          null,
          [drive.DriveApi.driveReadonlyScope],
        ),
      );

      final driveApi = drive.DriveApi(authClient);

      String currentFolderId = 'root';
      drive.File? selectedFile;

      while (selectedFile == null) {
        final fileList = await driveApi.files.list(
          spaces: 'drive',
          q: "'$currentFolderId' in parents and (mimeType = 'application/vnd.google-apps.folder' or mimeType contains 'video/')",
          $fields: 'files(id, name, mimeType, size)',
        );

        final files = fileList.files;
        if (files == null || files.isEmpty) return null;

        // Separate folders and video files, then sort them
        final folders = files.where((file) => file.mimeType == 'application/vnd.google-apps.folder').toList()
          ..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
        final videoFiles = files.where((file) => file.mimeType!.contains('video/')).toList()
          ..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
        final sortedFiles = [...folders, ...videoFiles];

        selectedFile = await showDialog<drive.File>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(currentFolderId == 'root' ? 'Select a video from Google Drive' : 'Select a folder or video'),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  itemCount: sortedFiles.length + (currentFolderId != 'root' ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == 0 && currentFolderId != 'root') {
                      return ListTile(
                        leading: const Icon(Icons.arrow_upward),
                        title: const Text('..'),
                        onTap: () => Navigator.of(context).pop(drive.File()..id = '..'),
                      );
                    }
                    final fileIndex = currentFolderId != 'root' ? index - 1 : index;
                    final file = sortedFiles[fileIndex];
                    final isFolder = file.mimeType == 'application/vnd.google-apps.folder';
                    return ListTile(
                      leading: Icon(isFolder ? Icons.folder : Icons.video_file),
                      title: Text(file.name ?? 'Unnamed file'),
                      subtitle: Text(isFolder ? 'Folder' : 'Size: ${_formatFileSize(file.size)}'),
                      onTap: () => Navigator.of(context).pop(file),
                    );
                  },
                ),
              ),
            );
          },
        );

        if (selectedFile == null) return null;

        if (selectedFile.id == '..') {
          if (currentFolderId != 'root') {
            final parentFolder = await driveApi.files.get(currentFolderId, $fields: 'parents') as drive.File;
            currentFolderId = parentFolder.parents?.first ?? 'root';
          }
          selectedFile = null;
        } else if (selectedFile.mimeType == 'application/vnd.google-apps.folder') {
          currentFolderId = selectedFile.id!;
          selectedFile = null;
        }
      }

      // Get the file metadata
      final fileMetadata = await driveApi.files.get(
        selectedFile.id!,
        $fields: 'id,name,size,mimeType,thumbnailLink,videoMediaMetadata',
      ) as drive.File;

      // Get the thumbnail URL
      final thumbnailUrl = fileMetadata.thumbnailLink;

      // Create a direct streaming URL for the video
      final baseUrl = 'https://www.googleapis.com/drive/v3/files/${fileMetadata.id}';

      if (thumbnailUrl == null) {
        print("No thumbnail available for this file.");
      } else {
        print("Thumbnail URL: $thumbnailUrl");
      }

      print("Base URL: $baseUrl");

      // Get a fresh access token to ensure it doesn't expire quickly
      final freshAuth = await account.authentication;

      // Extract video metadata if available
      final videoMetadata = fileMetadata.videoMediaMetadata;
      final width = videoMetadata?.width?.toString() ?? '';
      final height = videoMetadata?.height?.toString() ?? '';
      final durationMillis = videoMetadata?.durationMillis?.toString() ?? '';
      print('width: $width');
      print('height: $height');
      print('durationMillis: $durationMillis');
      return {
        'id': fileMetadata.id ?? '',
        'auth_token': freshAuth.accessToken ?? '',
        'name': fileMetadata.name ?? 'unnamed_file',
        'size': fileMetadata.size?.toString() ?? '0',
        'mimeType': fileMetadata.mimeType ?? 'application/octet-stream',
        'thumbnailUrl': thumbnailUrl ?? '',
        'downloadUrl': '$baseUrl?key=AIzaSyB3loMzJnzOtB_0MT3QiR6hmoK8tEOCYi0',
        'width': width,
        'height': height,
        'durationMillis': durationMillis,
      };
    } catch (error) {
      print('Error picking file from Google Drive: $error');
      return null;
    }
  }

  static String _formatFileSize(String? sizeString) {
    if (sizeString == null) return 'Unknown size';
    int size = int.tryParse(sizeString) ?? 0;
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    var i = 0;
    double formattedSize = size.toDouble();
    while (formattedSize >= 1024 && i < suffixes.length - 1) {
      formattedSize /= 1024;
      i++;
    }
    return '${formattedSize.toStringAsFixed(2)} ${suffixes[i]}';
  }
}