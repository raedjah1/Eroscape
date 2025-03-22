import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pov/models/story_option.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/models/vision_request.dart';
import 'package:pov/screens/spectator_screens/interactive_story_page.dart';
import 'package:pov/themes/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/poll.dart';
import '../../models/story_node.dart';
import 'api_integration_service.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:pov/utils/input_sanitizer.dart';
import 'package:video_player/video_player.dart';

class VisionService {
  final APIIntegrationService apiService;
  final String baseUrl = '${apiBaseUrl}visions';
  // For creator visions request cancellation
  CancelToken? _creatorVisionsCancelToken;
  // For search request cancellation
  CancelToken? _searchCancelToken;
  final Dio _dio = Dio();

  VisionService(this.apiService) {
    // Configure Dio instance
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    _dio.options.sendTimeout = const Duration(seconds: 30);
  }

  // Cancel any active creator visions requests
  void cancelCreatorVisionsRequests() {
    if (_creatorVisionsCancelToken != null) {
      print('Cancelling creator visions request');
      _creatorVisionsCancelToken!.cancel('Request was cancelled');
      _creatorVisionsCancelToken = null;
    }
  }
  
  // Cancel any active search requests
  void cancelSearchRequests() {
    if (_searchCancelToken != null) {
      print('Cancelling search request');
      _searchCancelToken!.cancel('Search request was cancelled');
      _searchCancelToken = null;
    }
  }

  // Helper to handle DioExceptions and specifically handle cancellations
  Map<String, dynamic> handleDioException(DioException e, String operation) {
    if (e.type == DioExceptionType.cancel) {
      print('$operation request was cancelled');
      return {'error': false, 'message': 'Request cancelled', 'results': []};
    }
    
    // Check if this is a 400 error, which likely means "no more items" for pagination
    if (e.response?.statusCode == 400) {
      print('$operation got 400 error - likely pagination end: ${e.message}');
      // Return a special response for 400 errors
      return {
        'error': true, 
        'pagination_end': true,
        'message': 'No more content available',
        'results': []
      };
    }
    
    print('Error in $operation: ${e.message}');
    return {'error': true, 'message': 'Error in $operation: ${e.message}'};
  }

  // URL: /create-vision/
  Future<Map<String, dynamic>> uploadVision(
    String videoPath,
    String thumbnailPath,
    String title,
    String description,
    List<String> hashtags,
    bool isHighlight,
    Function(double) onProgress,
    Function(String) onError,
    {String aspectRatio = '16:9',
    String stereoMapping = 'Normal',
    String maxResolution = '2160p',
    bool isInteractive = false,
    String accessType = 'free',
    double? priceCredits,
    VisionRequest? visionRequest}
  ) async {
    try {
      // Input sanitization for title, description, and hashtags
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;
      final sanitizedHashtags = hashtags.map((h) => InputSanitizer.sanitizeHashtag(h) ?? h).toList();

      // Extract video duration before uploading
      int videoDurationInSeconds = 0;
      try {
        final tempVideoPlayerController = VideoPlayerController.file(File(videoPath));
        await tempVideoPlayerController.initialize();
        videoDurationInSeconds = tempVideoPlayerController.value.duration.inSeconds;
        debugPrint('Extracted video duration: $videoDurationInSeconds seconds');
        await tempVideoPlayerController.dispose();
      } catch (e) {
        debugPrint('Error extracting video duration: $e');
        // Continue with upload even if duration extraction fails
      }

      // 1. Create vision metadata on your backend using multipart form data so that the thumbnail file is uploaded
      final dio = Dio();
      // Add timeout settings
      dio.options.connectTimeout = const Duration(seconds: 30);
      dio.options.receiveTimeout = const Duration(seconds: 30);
      dio.options.sendTimeout = const Duration(minutes: 30); // Longer timeout for upload


      // Convert stereo mapping to match backend expected format
      String convertedStereoMapping = stereoMapping.toLowerCase();
      if (convertedStereoMapping == 'normal') {
        convertedStereoMapping = 'normal';
      } else if (convertedStereoMapping == 'side by side') {
        convertedStereoMapping = 'sidebyside';
      } else if (convertedStereoMapping == 'top bottom') {
        convertedStereoMapping = 'topbottom';
      }
      
      print('Converted stereo mapping: $convertedStereoMapping');

      FormData myFormData = FormData();
      myFormData.fields.add(MapEntry('title', sanitizedTitle));
      myFormData.fields.add(MapEntry('description', sanitizedDescription));
      myFormData.fields.add(MapEntry('interests', sanitizedHashtags.join(',')));
      myFormData.fields.add(MapEntry('views', '0'));
      myFormData.fields.add(MapEntry('is_highlight', isHighlight.toString()));
      myFormData.fields.add(MapEntry('aspect_ratio', aspectRatio));
      myFormData.fields.add(MapEntry('stereo_mapping', convertedStereoMapping));
      myFormData.fields.add(MapEntry('is_interactive', isInteractive ? 'true' : 'false'));
      myFormData.fields.add(MapEntry('access_type', accessType));
      
      // Add video duration if successfully extracted
      if (videoDurationInSeconds > 0) {
        myFormData.fields.add(MapEntry('duration', videoDurationInSeconds.toString()));
        debugPrint('Added duration to vision data: $videoDurationInSeconds seconds');
      }
      
      if (priceCredits != null) {
        myFormData.fields.add(MapEntry('price_credits', priceCredits.toString()));
      }
      if (visionRequest != null) {
        myFormData.fields.add(MapEntry('vision_request_id', visionRequest.id.toString()));
      }
      print('Thumbnail path: $thumbnailPath');
      // Attach the thumbnail file itself instead of just passing its path
      myFormData.files.add(MapEntry('thumbnail', await MultipartFile.fromFile(thumbnailPath)));

      final metadataResponse = await dio.post(
        '$baseUrl/create-vision/',
        data: myFormData,
        options: Options(
          headers: {'Authorization': 'Token ${apiService.token}'},
          validateStatus: (status) => status! < 500,
        ),
      );

      print('Metadata response: ${metadataResponse.statusCode}');
      print('Metadata response: ${metadataResponse.data}');

      if (metadataResponse.statusCode != 200) {
        final errorMsg = 'Failed to create vision metadata: ${metadataResponse.data}';
        onError(errorMsg);
        // No need to notify backend here since vision creation failed
        return {'error': true, 'message': 'Failed to create vision metadata'};
      }

      final metadataResult = metadataResponse.data;
      final String visionKey = metadataResult['id'].toString();
      final String downloadUrl = metadataResult['get_url'];

      // 2. Upload the video file to Backblaze B2
      final b2Data = metadataResult['b2data'];
      if (b2Data == null) {
        final errorMsg = 'Failed to get Backblaze B2 upload data';
        onError(errorMsg);
        _notifyBackendOfFailure(visionKey, errorMsg, videoPath);
        return {'error': true, 'message': errorMsg};
      }

      try {
        // Read the file content
        final File videoFile = File(videoPath);
        final List<int> videoBytes = await videoFile.readAsBytes();
        final contentLength = videoBytes.length;

        // Create headers required for B2 upload
        final Map<String, String> headers = {
          'Authorization': b2Data['authorizationToken'],
          'Content-Type': b2Data['contentType'],
          'Content-Length': contentLength.toString(),
          'X-Bz-File-Name': b2Data['fileName'],
          'X-Bz-Content-Sha1': 'do_not_verify', // For larger files, we skip SHA1 verification
        };

        // Upload the file to B2
        final uploadResponse = await dio.post(
          b2Data['uploadUrl'],
          data: Stream.fromIterable([videoBytes]),
          options: Options(
            headers: headers,
            sendTimeout: const Duration(minutes: 30),
            contentType: b2Data['contentType'],
          ),
          onSendProgress: (int sent, int total) {
            final progress = sent / total;
            print('CurrentProgress: $progress');
            onProgress(progress);
          },
        );

        if (uploadResponse.statusCode != 200) {
          final errorMsg = 'Failed to upload video to Backblaze B2: ${uploadResponse.statusMessage}';
          onError(errorMsg);
          print('Upload response: ${uploadResponse.toString()}');
          print('Upload response status code: ${uploadResponse.statusCode}');
          _notifyBackendOfFailure(visionKey, errorMsg, downloadUrl);
          return {'error': true, 'message': 'Failed to upload video to Backblaze B2'};
        }

        print('Upload response: ${uploadResponse.toString()}');
        print('Upload response status code: ${uploadResponse.statusCode}');
        print('B2 upload successful, file URL: ${metadataResult['get_url']}');

        // 3. Send URL to backend for encoding
        try {
          final encodingResponse = await dio.post(
            '$streamingEnvBaseUrl/api/upload',
            data: jsonEncode({
              'vision_key': visionKey,
              'url': metadataResult['get_url'],
              'max_resolution': maxResolution,  // Use maxResolution parameter
              'is_vision_request': (visionRequest != null),
            }),
            options: Options(
              headers: {
                'Content-Type': 'application/json'
              },
            ),
          );

          print('Encoding response: ${encodingResponse.toString()}');
          print('Encoding response status code: ${encodingResponse.statusCode}');

          if (encodingResponse.statusCode != 200) {
            final errorMsg = 'There was an error encoding the vision. Please try again';
            onError(errorMsg);
            _notifyBackendOfFailure(visionKey, errorMsg, downloadUrl);
            return {
              'error': true,
              'message': errorMsg
            };
          }

          final encodingResult = encodingResponse.data;
          metadataResult['hls_url'] = encodingResult['hls_url'];

          return metadataResult;
        } catch (encodingError) {
          final errorMsg = 'Error in encoding step: $encodingError';
          print(errorMsg);
          onError(errorMsg);
          _notifyBackendOfFailure(visionKey, errorMsg, downloadUrl);
          return {'error': true, 'message': errorMsg};
        }
      } catch (uploadError) {
        final errorMsg = 'Error during B2 upload: $uploadError';
        print(errorMsg);
        onError(errorMsg);
        _notifyBackendOfFailure(visionKey, errorMsg, videoPath);
        return {'error': true, 'message': errorMsg};
      }
    } catch (error) {
      final errorMsg = 'Error uploading vision: $error';
      print(errorMsg);
      onError('There was an error uploading vision: $error');
      // We can't notify the backend here because we don't have visionKey
      return {'error': true, 'message': 'There was an error uploading vision'};
    }
  }

  // Helper method to notify backend of upload failures
  Future<void> _notifyBackendOfFailure(String visionId, String errorMsg, String originalUrl) async {
    try {
      final dio = Dio();
      final uploadCompleteUrl = '$apiBaseUrl/visions/upload-complete/';
      
      final payload = {
        'api_key': '8f4a9c2e7b6d1f3a5e0d9c8b7f2a1e6d',
        'vision_id': visionId,
        'success': false,
        'error': errorMsg,
        'original_url': originalUrl
      };
      
      print('Notifying backend of upload failure: $payload');
      
      await dio.post(
        uploadCompleteUrl,
        data: payload,
        options: Options(
          headers: {'Content-Type': 'application/json'},
          validateStatus: (status) => true, // Accept any status code
        ),
      );
      
      print('Backend notification sent successfully');
    } catch (e) {
      print('Failed to notify backend of upload failure: $e');
    }
  }

  // URL: /create-interactive-story/
  Future<Map<String, dynamic>> createInteractiveStory(
    String title,
    String description,
    List<String> hashtags,
    List<StoryNode> storyNodes, {
    String accessType = 'free',
    double? priceCredits,
    VisionRequest? visionRequest,
    String? thumbnail,
    String aspectRatio = '16:9',
    String stereoMapping = 'normal',
  }) async {
    print('Creating interactive story with nodes: ${storyNodes.map((node) => 'StoryNode(id: ${node.id}, title: ${node.question}, options: ${node.options.map((opt) => 'StoryOption(text: ${opt.text}, nextNodeId: ${opt.nextNodeId}, pk: ${opt.pk})')})')}');
    try {
      // Input sanitization for title and description
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;
      final sanitizedHashtags = hashtags.map((h) => InputSanitizer.sanitizeHashtag(h) ?? h).toList();

      // Convert stereo mapping to match backend expected format
      String convertedStereoMapping = stereoMapping.toLowerCase();
      if (convertedStereoMapping == 'normal') {
        convertedStereoMapping = 'normal';
      } else if (convertedStereoMapping == 'side by side') {
        convertedStereoMapping = 'sidebyside';
      } else if (convertedStereoMapping == 'top bottom') {
        convertedStereoMapping = 'topbottom';
      }

      final dio = Dio();
      FormData formData = FormData();
      formData.fields.add(MapEntry('title', sanitizedTitle));
      formData.fields.add(MapEntry('description', sanitizedDescription));
      formData.fields.add(MapEntry('hashtags', sanitizedHashtags.join(',')));
      // Encode the list of nodes as a JSON string
      formData.fields.add(MapEntry('nodes', jsonEncode(storyNodes.map((node) => node.toJson()).toList())));
      formData.fields.add(MapEntry('access_type', accessType));
      formData.fields.add(MapEntry('aspect_ratio', aspectRatio));
      formData.fields.add(MapEntry('stereo_mapping', convertedStereoMapping));
      if (priceCredits != null) {
        formData.fields.add(MapEntry('price_credits', priceCredits.toString()));
      }
      if (visionRequest != null) {
        formData.fields.add(MapEntry('vision_request_id', visionRequest.id.toString()));
      }
      if (thumbnail != null) {
        // Attach the thumbnail file itself rather than just sending its path
        formData.files.add(MapEntry('thumbnail', await MultipartFile.fromFile(thumbnail)));
      }

      final response = await dio.post(
        '$baseUrl/create-interactive-story/',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Token ${apiService.token}',
          },
          validateStatus: (status) => status! < 500,
        ),
      );

      print('Interactive story response: ${response.data}');

      if (response.statusCode != 200) {
        return {
          'error': true,
          'message': 'Failed to create interactive story: ${response.data}'
        };
      }

      return response.data;
    } catch (error) {
      print('Error creating interactive story: $error');
      return {
        'error': true,
        'message': 'Error creating interactive story: $error'
      };
    }
  }

  // URL: /create-live-vision/
  Future<Map<String, dynamic>> createLiveVision(
    String title,
    String description,
    List<String> interests,
    String thumbnailPath,
    {String accessType = 'free',
    double? priceCredits}
  ) async {
    try {
      // Input sanitization for title and description
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;
      final sanitizedInterests = interests.map((i) => InputSanitizer.sanitizeHashtag(i) ?? i).toList();

      final request = http.MultipartRequest(
          "POST", Uri.parse('$baseUrl/create-live-vision/'));
      
      // Create a Map to hold all the fields
      Map<String, String> fields = {
        'title': sanitizedTitle,
        'description': sanitizedDescription,
        'interests': sanitizedInterests.join(','),
        'access_type': accessType,
        if (priceCredits != null) 'price_credits': priceCredits.toString(),
      };

      // Add all fields to the request at once
      request.fields.addAll(fields);

      if (thumbnailPath.isNotEmpty) {
        final thumbnailFile =
            await http.MultipartFile.fromPath('thumbnail', thumbnailPath);
        request.files.add(thumbnailFile);
      }

      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error creating live vision: $error'};
    }
  }

  // URL: /upload-thumbnail/{vision_pk}/
  Future<Map<String, dynamic>> uploadThumbnail(
      String thumbnailPath, int visionPk) async {
    try {
      final request = http.MultipartRequest(
          "PUT", Uri.parse('$baseUrl/upload-thumbnail/$visionPk/'));
      final thumbnailFile =
          await http.MultipartFile.fromPath('thumbnail', thumbnailPath);
      request.files.add(thumbnailFile);
      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error uploading thumbnail: $error'};
    }
  }

  // URL: /vision-info/{vision_pk}/
  Future<Map<String, dynamic>> getVisionInfo(int visionPk) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/vision-info/$visionPk/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      debugPrint('Vision info response for vision $visionPk: ${response.body}');
      return jsonDecode(response.body);
    } catch (error) {
      return {'error': true, 'message': 'Error getting vision info: $error'};
    }
  }

  // URL: /recommended-visions/
  Future<Map<String, dynamic>> getRecommendedVisions({
    int page = 1,
    String? interest,
    int cacheDurationMinutes = 30,
  }) async {
    try {
      // First check if we can resolve the domain
      if (!await _canResolveHost()) {
        print('DNS resolution failed for ${apiBaseUrl} - returning cached error response');
        return {
          'error': true,
          'message': 'Unable to connect to the server. Please check your internet connection.',
          'is_network_error': true
        };
      }
      
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        return {'error': true, 'message': 'Token is missing'};
      }

      final queryParams = {
        'page': page.toString(),
        if (interest != null) 'interest': interest,
      };

      final response = await http.get(
        Uri.parse('$baseUrl/recommended-visions/').replace(queryParameters: queryParams),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );
      print('Recommended visions response code: ${response.statusCode}');
      if (response.body.isNotEmpty && response.statusCode == 200) {
        try {
          final decodedBody = jsonDecode(response.body);
          if (decodedBody['results'] != null && decodedBody['results'].isNotEmpty) {
            print('Recommended visions response: First vision title: ${decodedBody['results'][0]['title']}');
          } else {
            print('Recommended visions response: Empty results list');
          }
          return decodedBody;
        } catch (e) {
          print('Error decoding response body: $e');
          return {
            'error': true,
            'message': 'Failed to decode response from server',
          };
        }
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch recommended visions. Status: ${response.statusCode}',
        };
      }
    } on SocketException catch (e) {
      print('Socket error getting recommended visions: $e');
      return {
        'error': true,
        'message': 'Network error: Unable to connect to the server',
        'is_network_error': true
      };
    } catch (error) {
      final errorString = error.toString().toLowerCase();
      final isNetworkError = errorString.contains('socket') || 
                            errorString.contains('connection') ||
                            errorString.contains('network') ||
                            errorString.contains('host lookup') ||
                            errorString.contains('dns');
      
      print('Error getting recommended visions: $error');
      return {
        'error': true, 
        'message': 'Error getting recommended visions: $error',
        'is_network_error': isNetworkError
      };
    }
  }
  
  // Helper method to check if we can resolve the API hostname
  Future<bool> _canResolveHost() async {
    try {
      // Parse the API base URL to get the hostname
      final uri = Uri.parse(apiBaseUrl);
      final host = uri.host;
      
      // Try to resolve the hostname
      print('Attempting to resolve host: $host');
      final result = await InternetAddress.lookup(host);
      
      // If we get here, the lookup was successful
      print('Host lookup succeeded for $host: ${result.first.address}');
      return true;
    } catch (e) {
      print('Host lookup failed: $e');
      return false;
    }
  }

  // URL: /visions-by-creator/{pk}/
  Future<Map<String, dynamic>> getVisionsByCreator(int creatorId, {int page = 1, String interest = '', bool clearExisting = true, bool isCreatorVisions = false}) async {
    // Cancel any active request
    cancelCreatorVisionsRequests();
    
    // Create a new token for this request
    _creatorVisionsCancelToken = CancelToken();
    
    try {
      print('Getting visions by creator $creatorId, page $page, interest: "$interest", clearExisting: $clearExisting');
      
      // Retrieve the authentication token from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        return {'error': true, 'message': 'Authentication token is missing'};
      }
      
      // Create query parameters
      final queryParams = {
        'page': page.toString(),
      };
      
      if (interest.isNotEmpty) {
        queryParams['interest'] = interest;
      }

      if (isCreatorVisions) {
        queryParams['is_creator_visions'] = 'true';
      }
      
      // Make the GET request using Dio with cancel token
      final response = await _dio.get(
        '$baseUrl/visions-by-creator/$creatorId/',
        queryParameters: queryParams,
        options: Options(
          headers: {
            'Authorization': 'Token $token',
            'Content-Type': 'application/json',
          },
        ),
        cancelToken: _creatorVisionsCancelToken,
      );
      
      print('Creator visions response status: ${response.statusCode}');

      // Check if the response is successful
      if (response.statusCode == 200) {
        return response.data;
      } else if (response.statusCode == 404) {
        return {
          'error': true,
          'message': 'Creator not found. Status code: 404',
        };
      } else {
        // Handle unsuccessful response
        return {
          'error': true,
          'message': 'Failed to fetch visions for creator. Status code: ${response.statusCode}',
        };
      }
    } on DioException catch (e) {
      // Handle Dio specific errors
      return handleDioException(e, 'getVisionsByCreator');
    } catch (error) {
      // Catch and log any errors during the request
      print('Error fetching visions for creator $creatorId: $error');
      return {'error': true, 'message': 'Error fetching visions for creator $creatorId: $error'};
    }
  }


  // URL: /visions-by-interest/
  Future<Map<String, dynamic>> getVisionsByInterest(List<String> interests,
      {int page = 1}) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/visions-by-interest/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'interests': interests}),
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting visions by interest: $error');
      return {'error': true, 'message': 'Error getting visions by interest'};
    }
  }

  /**
   * Like or unlike a vision.
   * 
   * If the vision is currently disliked, the dislike will be automatically removed before liking.
   * If the vision is already liked, it will be unliked.
   * 
   * This implementation includes:
   * - Retry logic (up to 2 retries with exponential backoff)
   * - Consistent error response format
   * - Verbose logging for debugging
   * 
   * @param visionPk The primary key of the vision to like/unlike
   * @return A Map containing success status, message, and updated like/dislike counts
   */
  Future<Map<String, dynamic>> likeOrUnlikeVision(int visionPk) async {
    const int maxRetries = 2;
    int attemptCount = 0;
    
    while (attemptCount <= maxRetries) {
      try {
        print('Attempting to like/unlike vision $visionPk (attempt ${attemptCount + 1}/${maxRetries + 1})');
        
        final response = await http.post(
          Uri.parse('$baseUrl/like-vision/$visionPk/'),
          headers: {'Authorization': 'Token ${apiService.token}'},
        );

        print('Like or unlike vision response: Status ${response.statusCode}, Body: ${response.body}');
        
        if (response.statusCode == 200 || response.statusCode == 202) {
          final data = jsonDecode(response.body);
          print('Successfully like/unlike vision $visionPk - parsed response: $data');
          
          return {
            'success': true,
            'message': data['message'],
            'likes': data['likes'],
            'dislikes': data['dislikes'],
          };
        }
        
        // If we receive a 429 (too many requests), retry after a delay
        if (response.statusCode == 429) {
          attemptCount++;
          if (attemptCount <= maxRetries) {
            final backoffDuration = Duration(milliseconds: 500 * (1 << attemptCount)); // Exponential backoff
            print('Received 429 Too Many Requests, retrying after ${backoffDuration.inMilliseconds}ms');
            await Future.delayed(backoffDuration);
            continue;
          }
        }
        
        // For other status codes, return an error
        print('Failed to like/unlike vision $visionPk: Server returned ${response.statusCode}, body: ${response.body}');
        return {
          'success': false,
          'message': 'Failed to like/unlike vision: Server returned ${response.statusCode}',
          'likes': null,
          'dislikes': null,
        };
      } catch (e) {
        print('Error in likeOrUnlikeVision: $e');
        attemptCount++;
        
        // If we've reached max retries, give up and return error
        if (attemptCount > maxRetries) {
          print('Error in likeOrUnlikeVision after $maxRetries retries: $e');
          return {
            'success': false,
            'message': 'Failed to update like status after multiple attempts: $e',
            'likes': null,
            'dislikes': null,
          };
        }
        
        // Wait briefly before retrying (with exponential backoff)
        final backoffDuration = Duration(milliseconds: 300 * attemptCount);
        await Future.delayed(backoffDuration);
        
        print('Retrying likeOrUnlikeVision (attempt $attemptCount): $e');
      }
    }
    
    // This shouldn't be reached but just in case
    return {
      'success': false,
      'message': 'Failed to update like status',
      'likes': null,
      'dislikes': null,
    };
  }

  /**
   * Dislike or undislike a vision.
   * 
   * If the vision is currently liked, the like will be automatically removed before disliking.
   * If the vision is already disliked, it will be undisliked.
   * 
   * This implementation includes:
   * - Retry logic (up to 2 retries with exponential backoff)
   * - Consistent error response format
   * - Verbose logging for debugging
   * 
   * @param visionPk The primary key of the vision to dislike/undislike
   * @return A Map containing success status, message, and updated like/dislike counts
   */
  Future<Map<String, dynamic>> dislikeOrUndislikeVision(int visionPk) async {
    const int maxRetries = 2;
    int attemptCount = 0;
    
    while (attemptCount <= maxRetries) {
      try {
        print('Attempting to dislike/undislike vision $visionPk (attempt ${attemptCount + 1}/${maxRetries + 1})');
        
        final response = await http.post(
          Uri.parse('$baseUrl/dislike-vision/$visionPk/'),
          headers: {'Authorization': 'Token ${apiService.token}'},
        );

        print('Dislike or undislike vision response: Status ${response.statusCode}, Body: ${response.body}');
        
        if (response.statusCode == 200 || response.statusCode == 202) {
          final data = jsonDecode(response.body);
          print('Successfully dislike/undislike vision $visionPk - parsed response: $data');
          
          return {
            'success': true,
            'message': data['message'],
            'likes': data['likes'],
            'dislikes': data['dislikes'],
          };
        }
        
        // If we receive a 429 (too many requests), retry after a delay
        if (response.statusCode == 429) {
          attemptCount++;
          if (attemptCount <= maxRetries) {
            final backoffDuration = Duration(milliseconds: 500 * (1 << attemptCount)); // Exponential backoff
            print('Received 429 Too Many Requests, retrying after ${backoffDuration.inMilliseconds}ms');
            await Future.delayed(backoffDuration);
            continue;
          }
        }
        
        // For other status codes, return an error
        print('Failed to dislike/undislike vision $visionPk: Server returned ${response.statusCode}, body: ${response.body}');
        return {
          'success': false,
          'message': 'Failed to dislike/undislike vision: Server returned ${response.statusCode}',
          'likes': null,
          'dislikes': null,
        };
      } catch (e) {
        print('Error in dislikeOrUndislikeVision: $e');
        attemptCount++;
        
        // If we've reached max retries, give up and return error
        if (attemptCount > maxRetries) {
          print('Error in dislikeOrUndislikeVision after $maxRetries retries: $e');
          return {
            'success': false,
            'message': 'Failed to update dislike status after multiple attempts: $e',
            'likes': null,
            'dislikes': null,
          };
        }
        
        // Wait briefly before retrying (with exponential backoff)
        final backoffDuration = Duration(milliseconds: 300 * attemptCount);
        await Future.delayed(backoffDuration);
        
        print('Retrying dislikeOrUndislikeVision (attempt $attemptCount): $e');
      }
    }
    
    // This shouldn't be reached but just in case
    return {
      'success': false,
      'message': 'Failed to update dislike status',
      'likes': null,
      'dislikes': null,
    };
  }

  // URL: /subscriptions/
  Future<Map<String, dynamic>> getSubscriptionVisions({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/subscriptions/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting subscription visions: $error');
      return {'error': true, 'message': 'Error getting subscription visions'};
    }
  }

  Future<Map<String, dynamic>> getTrendingVisions({
    int page = 1,
    String? interest,
    int cacheDurationMinutes = 30,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      if (token.isEmpty) {
        return {'error': true, 'message': 'Token is missing'};
      }

      final queryParams = {
        'page': page.toString(),
        if (interest != null) 'interest': interest,
      };

      final response = await http.get(
        Uri.parse('$baseUrl/trending/').replace(queryParameters: queryParams),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('Request headers: ${response.request?.headers}');
      debugPrint('Response status code: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('Vision interests from API: ${(data['results'] as List).map((v) => v['interests']).toList()}');
        return data;
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch trending visions. Status code: ${response.statusCode}, Message: ${response.body}',
        };
      }
    } catch (error) {
      print('Error getting trending visions: $error');
      return {'error': true, 'message': 'Error getting trending visions: $error'};
    }
  }

  // URL: /visions-by-creator/{pk}/{category}/
  Future<Map<String, dynamic>> getVisionsByCreatorCategory(
      int creatorId, String category,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$baseUrl/visions-by-creator/$creatorId/$category/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting visions by creator category: $error');
      return {
        'error': true,
        'message': 'Error getting visions by creator category'
      };
    }
  }

  // URL: /end-live-vision/
  Future<bool> endLiveVision(int visionPk) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/end-live-vision/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
        body: jsonEncode({'vision_pk': visionPk}),
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error ending live vision: $error');
      return false;
    }
  }

  // URL: /comments/{comment_pk}/like/
  Future<bool> likeComment(int commentPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/comments/$commentPk/like/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error liking comment: $error');
      return false;
    }
  }

  // URL: /comments/{comment_pk}/unlike/
  Future<bool> unlikeComment(int commentPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/comments/$commentPk/unlike/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return response.statusCode == 200;
    } catch (error) {
      print('Error unliking comment: $error');
      return false;
    }
  }

  // URL: /search/
  Future<Map<String, dynamic>> searchVisions(String query,
      {String? interest, int page = 1}) async {
    try {
      // Cancel any previous search request
      cancelSearchRequests();
      
      // Create a new cancel token for this request
      _searchCancelToken = CancelToken();
      
      print('Starting search request for query: "$query", page: $page');
      
      final response = await _dio.post(
        '$baseUrl/search/?page=$page',
        data: jsonEncode({
          'search_text': query,
          if (interest != null) 'interest': interest,
        }),
        options: Options(
          headers: {
            'Authorization': 'Token ${apiService.token}',
            'Content-Type': 'application/json; charset=UTF-8',
          },
        ),
        cancelToken: _searchCancelToken,
      );
      
      print('Search request completed for query: "$query", page: $page');
      return response.data;
    } on DioException catch (e) {
      return handleDioException(e, 'searchVisions');
    } catch (error) {
      print('Error searching visions: $error');
      return {'error': true, 'message': 'Error searching visions: $error'};
    }
  }

  // URL: /{vision_id}/comments/
  Future<Map<String, dynamic>> getVisionComments(int visionId,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$visionId/comments/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting vision comments: $error');
      return {'error': true, 'message': 'Error getting vision comments'};
    }
  }

  // URL: /comment-replies/{comment_id}/
  Future<Map<String, dynamic>> getCommentReplies(int commentId,
      {int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/comment-replies/$commentId/?page=$page'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      return jsonDecode(response.body);
    } catch (error) {
      print('Error getting comment replies: $error');
      return {'error': true, 'message': 'Error getting comment replies'};
    }
  }

  // URL: /create-poll/
  Future<Poll?> createPoll(
      int visionId, String question, List<String> options) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/create-poll/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'vision_id': visionId,
          'question': question,
          'options': options,
        }),
      );
      if (response.statusCode == 201) {
        return Poll.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (error) {
      print('Error getting comment replies: $error');
      return null;
    }
  }

  // URL: /poll-details/{poll_id}/
  Future<Poll?> getPollDetails(int pollId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/poll-details/$pollId/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      if (response.statusCode == 200) {
        return Poll.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (error) {
      print('Error getting poll details: $error');
      return null;
    }
  }

  // URL: /submit-poll-vote/
  Future<bool> submitPollVote(int pollItemId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/submit-poll-vote/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'poll_item_id': pollItemId}),
      );
      return response.statusCode == 201;
    } catch (error) {
      print('Error submitting poll vote: $error');
      return false;
    }
  }

  Future<Map<String, dynamic>> uploadVisionFromGoogleDrive(
      String title,
      String description,
      List<String> hashtags,
      String thumbnailPath,
      String googleDriveUrl,
      String authToken,
      bool isHighlight,
      Function(double) onProgress,
      Function(String) onError,
      {String aspectRatio = '16:9',
      String stereoMapping = 'Normal',
      String maxResolution = '2160p',
      String accessType = 'free',
      double? priceCredits,
      VisionRequest? visionRequest}) async {
    try {
      // Input sanitization for title and description
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;
      final sanitizedHashtags = hashtags.map((h) => InputSanitizer.sanitizeHashtag(h) ?? h).toList();

      print('Stereo mapping: $stereoMapping');

      String convertedStereoMapping = stereoMapping.toLowerCase();
      if (convertedStereoMapping == 'normal') {
        convertedStereoMapping = 'normal';
      } else if (convertedStereoMapping == 'side by side') {
        convertedStereoMapping = 'sidebyside';
      } else if (convertedStereoMapping == 'top bottom') {
        convertedStereoMapping = 'topbottom';
      }
      // 1. Create vision metadata on your backend
      final payload = {
        'title': sanitizedTitle,
        'description': sanitizedDescription,
        'thumbnail': thumbnailPath,
        'interests': sanitizedHashtags.join(','),
        'views': 0,
        'is_highlight': isHighlight,
        'aspect_ratio': aspectRatio,
        'stereo_mapping': convertedStereoMapping,
        'access_type': accessType,
        if (priceCredits != null) 'price_credits': priceCredits,
        if (visionRequest != null) 'vision_request_id': visionRequest.id,
      };

      final dio = Dio();
      // Add timeout settings
      dio.options.connectTimeout = const Duration(seconds: 30);
      dio.options.receiveTimeout = const Duration(seconds: 30);
      dio.options.sendTimeout = const Duration(minutes: 30);

      final metadataResponse = await dio.post(
        '$baseUrl/create-vision/',
        data: payload,
        options: Options(
          headers: {'Authorization': 'Token ${apiService.token}'},
          validateStatus: (status) => status! < 500,
        ),
      );

      print('Metadata response: ${metadataResponse.statusCode}');
      print('Metadata response: ${metadataResponse.data}');

      if (metadataResponse.statusCode != 200) {
        onError('Failed to create vision metadata: ${metadataResponse.data}');
        return {'error': true, 'message': 'Failed to create vision metadata'};
      }

      final metadataResult = metadataResponse.data;
      final String visionKey = metadataResult['id'].toString();

      // 2. Send URL and token to encoding service
      final encodingResponse = await dio.post(
        '$streamingEnvBaseUrl/api/upload',
        data: jsonEncode({
          'vision_key': visionKey,
          'url': googleDriveUrl,
          'auth_token': authToken,
          'max_resolution': maxResolution,  // Use passed maxResolution
          'is_vision_request': visionRequest != null,
        }),
        options: Options(
          headers: {
            'Content-Type': 'application/json'
          },
        ),
      );

      print('Encoding response: ${encodingResponse.toString()}');
      print('Encoding response status code: ${encodingResponse.statusCode}');

      if (encodingResponse.statusCode != 200) {
        onError('There was an error encoding the vision. Please try again');
        return {
          'error': true,
          'message': 'There was an error encoding the vision. Please try again'
        };
      }

      final encodingResult = encodingResponse.data;
      metadataResult['hls_url'] = encodingResult['hls_url'];

      return metadataResult;
    } catch (error) {
      print('Error uploading vision: $error');
      onError('There was an error uploading vision: $error');
      return {'error': true, 'message': 'There was an error uploading vision'};
    }
  }

  Future<Map<String, dynamic>> createLiveVisionFromGoogleDrive(
      String title,
      String description,
      List<String> interests,
      String thumbnailPath,
      Map<String, dynamic> googleDriveFileInfo) async {
    try {
      final request = http.MultipartRequest(
          "POST", Uri.parse('$baseUrl/create-live-vision-from-google-drive/'));

      // Input sanitization for title and description
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;
      final sanitizedInterests = interests.map((i) => InputSanitizer.sanitizeHashtag(i) ?? i).toList();

      request.fields['title'] = sanitizedTitle;
      request.fields['description'] = sanitizedDescription;
      request.fields['interests'] = sanitizedInterests.join(',');
      request.fields['google_drive_file_id'] = googleDriveFileInfo['id'];
      request.fields['google_drive_access_token'] =
          googleDriveFileInfo['accessToken'];

      if (thumbnailPath.isNotEmpty) {
        final thumbnailFile =
            await http.MultipartFile.fromPath('thumbnail', thumbnailPath);
        request.files.add(thumbnailFile);
      }

      request.headers['Authorization'] = 'Token ${apiService.token}';
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (error) {
      return {
        'error': true,
        'message': 'Error creating live vision from Google Drive: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getFilteredVisions({
    required int creatorId,
    DateTime? startDate,
    DateTime? endDate,
    bool draftsOnly = false,
    String sortBy = 'Newest',
    String? searchQuery,
    List<String> hashtags = const [],
    int page = 1,
    bool clearExisting = true,
  }) async {
    // Cancel any active request
    cancelCreatorVisionsRequests();
    
    // Create a new token for this request
    _creatorVisionsCancelToken = CancelToken();
    
    try {
      print('Getting filtered visions - creatorId: $creatorId, page: $page, search: "$searchQuery", clearExisting: $clearExisting');
      
      // Create the request body
      final Map<String, dynamic> body = {
        'page': page,
        'drafts_only': draftsOnly,
        'sort_by': sortBy,
        if (startDate != null) 'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate.toIso8601String(),
        if (searchQuery != null && searchQuery.isNotEmpty) 'search': searchQuery,
        if (hashtags.isNotEmpty) 'hashtags': hashtags,
      };

      // Make the POST request using Dio with cancel token
      final response = await _dio.post(
        '$baseUrl/filtered-visions/$creatorId/',
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Token ${apiService.token}',
            'Content-Type': 'application/json',
          },
        ),
        cancelToken: _creatorVisionsCancelToken,
      );

      print('FilteredVisions Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        return response.data;
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch filtered visions. Status code: ${response.statusCode}',
        };
      }
    } on DioException catch (e) {
      // Handle Dio specific errors
      return handleDioException(e, 'getFilteredVisions');
    } catch (error) {
      print('Error getting filtered visions: $error');
      return {'error': true, 'message': 'Error getting filtered visions: $error'};
    }
  }

  // URL: /add-view/{vision_pk}/
  Future<Map<String, dynamic>> addView(int visionPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/add-view/$visionPk/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to update view count. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error adding view: $error');
      return {'error': true, 'message': 'Error adding view: $error'};
    }
  }

  // Update video duration on the server for persistence
  Future<bool> updateVisionDuration(int visionPk, int durationInSeconds) async {
    try {
      final url = '$baseUrl/$visionPk/update-duration/';
      debugPrint('Sending duration update to: $url');
      
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'duration': durationInSeconds.toString()},
      );
      
      if (response.statusCode == 200) {
        debugPrint('Server responded with success for duration update of vision $visionPk');
        return true;
      } else {
        debugPrint('Server error updating duration: Status ${response.statusCode}, Body: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Error updating vision duration on the server: $e');
      return false;
    }
  }

  // URL: /encoding-visions/
  Future<List<Vision>> getEncodingVisions() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/encoding-visions/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      print('EncodingVisions Response status: ${response.statusCode}');
      print('EncodingVisions Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final List<dynamic> visionJsonList = jsonDecode(response.body);
        return visionJsonList.map((json) => Vision.fromJson(json)).toList();
      } else {
        throw Exception('Failed to fetch encoding visions. Status: ${response.statusCode}');
      }
    } catch (error) {
      print('Error getting encoding visions: $error');
      return [];
    }
  }

  Future<Map<String, dynamic>> uploadInteractiveVisionNode(
    StoryNode node,
    String visionId,
    VisionRequest? visionRequest,
    Function(double) onProgress,
    Function(String) onError
  ) async {
    try {
      // Validate video URL
      if (node.videoUrl == null || node.videoUrl!.isEmpty) {
        final errorMsg = 'No video URL provided for option';
        onError(errorMsg);
        return {'error': true, 'message': errorMsg};
      }

      // Verify file exists if it's a local video
      if (node.isLocalVideo == true && !File(node.videoUrl!).existsSync()) {
        final errorMsg = 'Video file not found: ${node.videoUrl}';
        onError(errorMsg);
        return {'error': true, 'message': errorMsg};
      }

      final dio = Dio();
      dio.options.connectTimeout = const Duration(seconds: 30);
      dio.options.receiveTimeout = const Duration(seconds: 30);
      dio.options.sendTimeout = const Duration(minutes: 30);

      // Get B2 upload URL for this node
      final b2Response = await dio.get(
        '$baseUrl/get-node-upload-url/$visionId/${node.id}/',
        options: Options(
          headers: {'Authorization': 'Token ${apiService.token}'},
          validateStatus: (status) => status! < 500,
        ),
      );

      print('b2Response: ${b2Response.data}');

      if (b2Response.statusCode != 200) {
        final errorMsg = 'Failed to get upload URL for node video: ${b2Response.data}';
        onError(errorMsg);
        _notifyBackendOfFailure(visionId, errorMsg, node.videoUrl ?? 'unknown');
        return {'error': true, 'message': 'Failed to get upload URL for node'};
      }

      final b2Data = b2Response.data['b2data'];
      if (b2Data == null) {
        final errorMsg = 'Failed to get Backblaze B2 upload data';
        onError(errorMsg);
        _notifyBackendOfFailure(visionId, errorMsg, node.videoUrl ?? 'unknown');
        return {'error': true, 'message': errorMsg};
      }

      final String downloadUrl = b2Response.data['get_url'] ?? '';

      // Read the file content
      final File videoFile = File(node.videoUrl!);
      final List<int> videoBytes = await videoFile.readAsBytes();
      final contentLength = videoBytes.length;

      // Create headers required for B2 upload
      final Map<String, String> headers = {
        'Authorization': b2Data['authorizationToken'],
        'Content-Type': b2Data['contentType'],
        'Content-Length': contentLength.toString(),
        'X-Bz-File-Name': b2Data['fileName'],
        'X-Bz-Content-Sha1': 'do_not_verify', // For larger files, we skip SHA1 verification
      };

      // Upload file to B2
      try {
        final uploadResponse = await dio.post(
          b2Data['uploadUrl'],
          data: Stream.fromIterable([videoBytes]),
          options: Options(
            headers: headers,
            sendTimeout: const Duration(minutes: 30),
            contentType: b2Data['contentType'],
          ),
          onSendProgress: (int sent, int total) {
            final progress = sent / total;
            onProgress(progress);
          },
        );

        if (uploadResponse.statusCode != 200) {
          final errorMsg = 'Failed to upload node video to Backblaze B2: ${uploadResponse.statusMessage}';
          onError(errorMsg);
          print('Upload response: ${uploadResponse.toString()}');
          print('Upload response status code: ${uploadResponse.statusCode}');
          _notifyBackendOfFailure(visionId, errorMsg, node.videoUrl ?? 'unknown');
          return {'error': true, 'message': errorMsg};
        }

        print('node pk: ${node.id}');
        print('B2 upload successful, file URL: ${downloadUrl}');
        
        // Now encode
        try {
          final encodingResponse = await dio.post(
            '$streamingEnvBaseUrl/api/upload',
            data: jsonEncode({
              'vision_key': visionId,
              'node_pk': node.id,
              'url': downloadUrl,
              'max_resolution': '2160p',
              'is_interactive_option': true,
              'is_vision_request': visionRequest != null,
            }),
            options: Options(headers: {'Content-Type': 'application/json'}),
          );

          if (encodingResponse.statusCode != 200) {
            final errorMsg = 'Error encoding node video. Please try again';
            onError(errorMsg);
            _notifyBackendOfFailure(visionId, errorMsg, downloadUrl);
            return {'error': true, 'message': errorMsg};
          }

          return encodingResponse.data;
        } catch (encodingError) {
          final errorMsg = 'Error in encoding step: $encodingError';
          print(errorMsg);
          onError(errorMsg);
          _notifyBackendOfFailure(visionId, errorMsg, downloadUrl);
          return {'error': true, 'message': errorMsg};
        }
      } catch (uploadError) {
        final errorMsg = 'Failed to upload node video to Backblaze B2: $uploadError';
        print('Error uploading node: $uploadError');
        onError(errorMsg);
        _notifyBackendOfFailure(visionId, errorMsg, node.videoUrl ?? 'unknown');
        return {'error': true, 'message': errorMsg};
      }
    } catch (error) {
      final errorMsg = 'Error uploading the node video: $error';
      print(errorMsg);
      onError(errorMsg);
      // If we don't have visionId, we can't notify the backend
      if (visionId.isNotEmpty) {
        _notifyBackendOfFailure(visionId, errorMsg, node.videoUrl ?? 'unknown');
      }
      return {'error': true, 'message': errorMsg};
    }
  }

  Future<Map<String, dynamic>> createHighlight(
    int originalVisionId,
    Duration startTime,
    Duration endTime,
    String accessType,
  ) async {
    try {
      print("body: ${jsonEncode({
        'vision_id': originalVisionId,
        'start_time': startTime.inSeconds,
        'end_time': endTime.inSeconds,
        'access_type': accessType,
      })}");
      
      final response = await http.post(
        Uri.parse('$baseUrl/create-highlight/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'vision_id': originalVisionId,
          'start_time': startTime.inSeconds,
          'end_time': endTime.inSeconds,
          'access_type': accessType,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to create highlight. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error creating highlight: $error');
      return {'error': true, 'message': 'Error creating highlight: $error'};
    }
  }

  Future<Map<String, dynamic>> createVisionRequest({
    required int creatorId,
    required String title,
    required String description,
    double? budget,
    DateTime? deadline,
  }) async {
    try {
      // Input sanitization for title and description
      final sanitizedTitle = InputSanitizer.sanitizeText(title) ?? title;
      final sanitizedDescription = InputSanitizer.sanitizeText(description) ?? description;

      final response = await http.post(
        Uri.parse('$baseUrl/vision-requests/create/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'creator_id': creatorId,
          'title': sanitizedTitle,
          'description': sanitizedDescription,
          if (budget != null) 'budget': budget,
          if (deadline != null) 'deadline': deadline.toIso8601String(),
        }),
      );

      print('VisionRequest Response status: ${response.statusCode}');
      print('VisionRequest Response body: ${response.body}');

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to create vision request. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error creating vision request: $error');
      return {'error': true, 'message': 'Error creating vision request: $error'};
    }
  }

  Future<Map<String, dynamic>> getCreatorVisionRequests(
    int creatorId, {
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    int page = 1,
  }) async {
    try {
      final queryParams = {
        'page': page.toString(),
        if (status != null) 'status': status,
        if (startDate != null) 'start_date': startDate.toIso8601String(),
        if (endDate != null) 'end_date': endDate.toIso8601String(),
      };

      final response = await http.get(
        Uri.parse('$baseUrl/vision-requests/creator/$creatorId/').replace(queryParameters: queryParams),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
      );

      print('VisionRequests Response status: ${response.statusCode}');
      print('VisionRequests Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch side quests. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error fetching side quests: $error');
      return {'error': true, 'message': 'Error fetching side quests: $error'};
    }
  }

  Future<Map<String, dynamic>> cancelVisionRequest(int requestId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/vision-requests/$requestId/cancel/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
      );

      print('CancelRequest Response status: ${response.statusCode}');
      print('CancelRequest Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'error': true,
          'message': errorData['error'] ?? 'Failed to cancel vision request. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error cancelling vision request: $error');
      return {
        'error': true,
        'message': 'Error cancelling vision request: $error'
      };
    }
  }

  Future<Map<String, dynamic>> respondToVisionRequest(int requestId, String responseType) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        return {
          'error': true,
          'message': 'Authentication token is missing'
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/vision-requests/$requestId/respond/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'response': responseType,
        }),
      );

      print('RespondToRequest Response status: ${response.statusCode}');
      print('RespondToRequest Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'error': true,
          'message': errorData['error'] ?? 'Failed to respond to vision request. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error responding to vision request: $error');
      return {
        'error': true,
        'message': 'Error responding to vision request: $error'
      };
    }
  }

  Future<Map<String, dynamic>> fetchPrivateVisions(int creatorId, {int page = 1}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        return {'error': true, 'message': 'Authentication token is missing'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/private-visions/$creatorId/?page=$page'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch private visions. Status: ${response.statusCode}',
        };
      }
    } catch (error) {
      print('Error fetching private visions: $error');
      return {'error': true, 'message': 'Error fetching private visions: $error'};
    }
  }

  Future<Map<String, dynamic>> getHighlightedVisions(int creatorId, {int page = 1}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        return {'error': true, 'message': 'Authentication token is missing'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/highlighted-visions/$creatorId/?page=$page'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch highlighted visions. Status: ${response.statusCode}',
        };
      }
    } catch (error) {
      print('Error fetching highlighted visions: $error');
      return {'error': true, 'message': 'Error fetching highlighted visions: $error'};
    }
  }

  // Add check ban status method
  Future<Map<String, dynamic>> checkBanStatus() async {
    try {
      final response = await http.get(
        Uri.parse('${apiBaseUrl}users/check-ban-status/'),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to check ban status. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error checking ban status: $error');
      return {'error': true, 'message': 'Error checking ban status: $error'};
    }
  }

  // Send chat notification for side quests
  Future<Map<String, dynamic>> sendRequestChatNotification(int requestId, String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        return {'error': true, 'message': 'Authentication token is missing'};
      }

      final response = await http.post(
        Uri.parse('$baseUrl/vision-requests/$requestId/chat/notify/'),
        headers: {
          'Authorization': 'Token $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': message,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'error': true,
          'message': errorData['error'] ?? 'Failed to send chat notification. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error sending chat notification: $error');
      return {
        'error': true,
        'message': 'Error sending chat notification: $error'
      };
    }
  }

  Future<Map<String, dynamic>> getLatestLiveVision(int creatorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/creator-live-visions/$creatorId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          return {
            'success': true,
            'vision': data['results'][0]  // Return the first (latest) vision
          };
        }
        return {
          'success': true,
          'vision': null
        };
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch latest live vision. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error fetching latest live vision: $error');
      return {'error': true, 'message': 'Error fetching latest live vision: $error'};
    }
  }

  Future<Map<String, dynamic>> purchasePayPerView(int visionPk) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/purchase-pay-per-view/$visionPk/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'error': true,
          'message': errorData['error'] ?? 'Failed to purchase vision. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error purchasing pay-per-view vision: $error');
      return {
        'error': true,
        'message': 'Error purchasing pay-per-view vision: $error'
      };
    }
  }

  // URL: /ppv-visions/
  Future<Map<String, dynamic>> getPPVVisions({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/ppv-visions/?page=$page'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'error': true,
          'message': 'Failed to fetch PPV visions. Status: ${response.statusCode}'
        };
      }
    } catch (error) {
      print('Error fetching PPV visions: $error');
      return {'error': true, 'message': 'Error fetching PPV visions: $error'};
    }
  }

  // Added new method to get creator top POVs
  Future<Map<String, dynamic>> getCreatorTopPOVs(int creatorId, {int limit = 10}) async {
    try {
      final url = '$baseUrl/creator-top-povs/$creatorId/?limit=$limit';
      print('VisionService: Making API call to: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Token ${apiService.token}'},
      );
      
      print('VisionService: Response status: ${response.statusCode}');
      if (response.statusCode == 200) {
        print('VisionService: Successful response received');
        var responseData = json.decode(response.body);
        // Ensure results is never null
        if (!responseData.containsKey('results')) {
          responseData['results'] = [];
        }
        return responseData;
      } else {
        print('VisionService: Error response: ${response.body}');
        return {
          'error': true,
          'message': 'Failed to fetch top POVs: ${response.statusCode}',
          'results': [] // Add empty results array
        };
      }
    } catch (e, stackTrace) {
      print('VisionService: Exception in API call: $e');
      print('VisionService: Stack trace: $stackTrace');
      return {
        'error': true,
        'message': 'Error fetching top POVs: $e',
        'results': [] // Add empty results array
      };
    }
  }

  // Add a method to delete a vision
  Future<Map<String, dynamic>> deleteVision(int visionId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/delete-vision/$visionId/'),
        headers: {
          'Authorization': 'Token ${apiService.token}',
          'Content-Type': 'application/json; charset=UTF-8',
        },
      );
      
      if (response.statusCode == 204 || response.statusCode == 200) {
        return {'success': true};
      } else {
        return {'error': true, 'message': 'Failed to delete vision'};
      }
    } catch (error) {
      return {'error': true, 'message': error.toString()};
    }
  }
}
