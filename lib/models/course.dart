class Course {
  final String id;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String instructorName;
  final int totalWeeks;
  final String category;
  final String language;
  final bool isPublished;

  Course({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.instructorName,
    required this.totalWeeks,
    required this.category,
    required this.language,
    required this.isPublished,
  });

  // Convert Firestore data → Course object
  factory Course.fromMap(Map<String, dynamic> map, String id) {
    return Course(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      thumbnailUrl: map['thumbnailUrl'] ?? '',
      instructorName: map['instructorName'] ?? '',
      totalWeeks: (map['totalWeeks'] ?? 0).toInt(),
      category: map['category'] ?? '',
      language: map['language'] ?? 'English',
      isPublished: map['isPublished'] ?? false,
    );
  }

  // Convert Course object → Firestore data
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'thumbnailUrl': thumbnailUrl,
      'instructorName': instructorName,
      'totalWeeks': totalWeeks,
      'category': category,
      'language': language,
      'isPublished': isPublished,
    };
  }
}