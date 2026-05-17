class Week {
  final String id;
  final String courseId;
  final int weekNumber;
  final String title;

  Week({
    required this.id,
    required this.courseId,
    required this.weekNumber,
    required this.title,
  });

  factory Week.fromMap(Map<String, dynamic> map, String id, String courseId) {
    return Week(
      id: id,
      courseId: courseId,
      weekNumber: map['weekNumber'] ?? 0,
      title: map['title'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'weekNumber': weekNumber,
      'title': title,
    };
  }
}