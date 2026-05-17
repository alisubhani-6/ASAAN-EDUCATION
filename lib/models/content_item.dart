// Type of content
enum ContentType { video, document, quiz }

class ContentItem {
  final String id;
  final String weekId;
  final String courseId;
  final String title;
  final ContentType type;
  final int order;
  final String fileUrl;
  final int fileSize;
  final int duration;
  final String textContent; // ← ADD THIS

  bool isDownloaded;
  bool isCompleted;
  String? localPath;

  ContentItem({
    required this.id,
    required this.weekId,
    required this.courseId,
    required this.title,
    required this.type,
    required this.order,
    required this.fileUrl,
    required this.fileSize,
    required this.duration,
    this.textContent = '', // ← ADD THIS
    this.isDownloaded = false,
    this.isCompleted = false,
    this.localPath,
  });

  factory ContentItem.fromMap(
      Map<String, dynamic> map, String id, String weekId, String courseId) {
    return ContentItem(
      id: id,
      weekId: weekId,
      courseId: courseId,
      title: map['title'] ?? '',
      type: parseType(map['type']),
      order: (map['order'] ?? 0).toInt(),
      fileUrl: map['fileUrl'] ?? '',
      fileSize: (map['fileSize'] ?? 0).toInt(),
      duration: (map['duration'] ?? 0).toInt(),
      textContent: map['textContent'] ?? '', // ← ADD THIS
    );
  }

  static ContentType parseType(String? type) {
    switch (type) {
      case 'video':
        return ContentType.video;
      case 'document':
        return ContentType.document;
      case 'quiz':
        return ContentType.quiz;
      default:
        return ContentType.video;
    }
  }

  String get fileSizeFormatted {
    if (fileSize == 0) return '';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get durationFormatted {
    if (duration == 0) return '';
    final minutes = duration ~/ 60;
    final seconds = duration % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'type': type.name,
      'order': order,
      'fileUrl': fileUrl,
      'fileSize': fileSize,
      'duration': duration,
      'textContent': textContent, // ← ADD THIS
    };
  }
}
