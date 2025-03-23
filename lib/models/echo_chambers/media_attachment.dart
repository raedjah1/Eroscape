class MediaAttachment {
  final String id;
  final String type; // image, video, link, document
  final String url;
  final String? thumbnailUrl;
  final String? title;
  final String? description;
  final Map<String, dynamic>? metadata;
  
  const MediaAttachment({
    required this.id,
    required this.type,
    required this.url,
    this.thumbnailUrl,
    this.title,
    this.description,
    this.metadata,
  });
  
  // Factory constructor to create a MediaAttachment from JSON
  factory MediaAttachment.fromJson(Map<String, dynamic> json) {
    return MediaAttachment(
      id: json['id'] ?? '',
      type: json['type'] ?? 'image',
      url: json['url'] ?? '',
      thumbnailUrl: json['thumbnailUrl'],
      title: json['title'],
      description: json['description'],
      metadata: json['metadata'],
    );
  }
  
  // Convert a MediaAttachment instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'url': url,
      'thumbnailUrl': thumbnailUrl,
      'title': title,
      'description': description,
      'metadata': metadata,
    };
  }
  
  // Create a copy of this MediaAttachment with the given fields replaced
  MediaAttachment copyWith({
    String? id,
    String? type,
    String? url,
    String? thumbnailUrl,
    String? title,
    String? description,
    Map<String, dynamic>? metadata,
  }) {
    return MediaAttachment(
      id: id ?? this.id,
      type: type ?? this.type,
      url: url ?? this.url,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      metadata: metadata ?? this.metadata,
    );
  }
  
  // Get appropriate dimensions based on media type
  Map<String, double> getDisplayDimensions() {
    switch (type) {
      case 'image':
        return {'width': 300.0, 'height': 200.0};
      case 'video':
        return {'width': 320.0, 'height': 180.0};
      case 'link':
        return {'width': 300.0, 'height': 100.0};
      case 'document':
        return {'width': 300.0, 'height': 80.0};
      default:
        return {'width': 300.0, 'height': 150.0};
    }
  }

  // Static method to generate mock media attachments
  static List<MediaAttachment> getMockAttachments() {
    return [
      MediaAttachment(
        id: 'media_1',
        type: 'image',
        url: 'https://images.unsplash.com/photo-1661956602868-6ae368943878',
        thumbnailUrl: 'https://images.unsplash.com/photo-1661956602868-6ae368943878?w=200',
        title: 'Beautiful sunset',
        description: 'Captured during my recent trip',
      ),
      MediaAttachment(
        id: 'media_2',
        type: 'video',
        url: 'https://sample-videos.com/video123/mp4/720/big_buck_bunny_720p_1mb.mp4',
        thumbnailUrl: 'https://sample-videos.com/img/Sample-jpg-image-50kb.jpg',
        title: 'Demo Video',
        description: 'A short demonstration',
      ),
      MediaAttachment(
        id: 'media_3',
        type: 'link',
        url: 'https://flutter.dev',
        thumbnailUrl: 'https://storage.googleapis.com/cms-storage-bucket/70760bf1e88b184bb1bc.png',
        title: 'Flutter',
        description: 'Build apps for any screen',
      ),
      MediaAttachment(
        id: 'media_4',
        type: 'document',
        url: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        title: 'Sample PDF Document',
        description: 'A sample document for testing',
      ),
      MediaAttachment(
        id: 'media_5',
        type: 'image',
        url: 'https://images.unsplash.com/photo-1664574654529-b60630f33fdb',
        thumbnailUrl: 'https://images.unsplash.com/photo-1664574654529-b60630f33fdb?w=200',
        title: 'City skyline',
        description: 'Urban landscape photography',
      ),
    ];
  }
} 