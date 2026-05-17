class UserProgress {
  final String userId;
  final String courseId;
  final DateTime enrolledAt;
  final DateTime lastAccessedAt;
  final List<String> completedContentIds;
  final Map<String, int> quizScores; // quizId → score

  UserProgress({
    required this.userId,
    required this.courseId,
    required this.enrolledAt,
    required this.lastAccessedAt,
    required this.completedContentIds,
    required this.quizScores,
  });

  factory UserProgress.fromMap(
      Map<String, dynamic> map, String userId, String courseId) {
    return UserProgress(
      userId: userId,
      courseId: courseId,
      enrolledAt: map['enrolledAt']?.toDate() ?? DateTime.now(),
      lastAccessedAt: map['lastAccessedAt']?.toDate() ?? DateTime.now(),
      completedContentIds:
          List<String>.from(map['completedContentIds'] ?? []),
      quizScores: Map<String, int>.from(map['quizScores'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enrolledAt': enrolledAt,
      'lastAccessedAt': lastAccessedAt,
      'completedContentIds': completedContentIds,
      'quizScores': quizScores,
    };
  }

  // What % of course is done
  double completionPercentage(int totalContents) {
    if (totalContents == 0) return 0;
    return (completedContentIds.length / totalContents) * 100;
  }
}