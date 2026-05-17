import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course.dart';
import '../models/week.dart';
import '../models/content_item.dart';
import '../models/user_progress.dart';
import '../models/quiz_question.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get all published courses
  Future<List<Course>> getAllCourses() async {
    final snapshot = await _db
        .collection('courses')
        .where('isPublished', isEqualTo: true)
        .get();
    return snapshot.docs
        .map((doc) => Course.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Get courses a user is enrolled in
  Future<List<Course>> getEnrolledCourses(String userId) async {
    try {
      final userDoc = await _db.collection('users').doc(userId).get();
      final enrolledIds =
          List<String>.from(userDoc.data()?['enrolledCourses'] ?? []);

      if (enrolledIds.isEmpty) return [];

      final List<Course> courses = [];
      for (final id in enrolledIds) {
        final doc = await _db.collection('courses').doc(id).get();
        if (doc.exists) {
          courses.add(Course.fromMap(doc.data()!, doc.id));
        }
      }
      return courses;
    } catch (e) {
      return [];
    }
  }

  // Enroll user in a course
  Future<void> enrollInCourse(String userId, String courseId) async {
    await _db.collection('users').doc(userId).update({
      'enrolledCourses': FieldValue.arrayUnion([courseId]),
    });

    // Create progress document
    await _db
        .collection('progress')
        .doc(userId)
        .collection('courses')
        .doc(courseId)
        .set({
      'enrolledAt': FieldValue.serverTimestamp(),
      'lastAccessedAt': FieldValue.serverTimestamp(),
      'completedContentIds': [],
      'quizScores': {},
    });
  }

  // Get weeks of a course
  Future<List<Week>> getWeeks(String courseId) async {
    final snapshot = await _db
        .collection('courses')
        .doc(courseId)
        .collection('weeks')
        .orderBy('weekNumber')
        .get();
    return snapshot.docs
        .map((doc) => Week.fromMap(doc.data(), doc.id, courseId))
        .toList();
  }

  // Get contents of a week
  Future<List<ContentItem>> getContents(String courseId, String weekId) async {
    final snapshot = await _db
        .collection('courses')
        .doc(courseId)
        .collection('weeks')
        .doc(weekId)
        .collection('contents')
        .orderBy('order')
        .get();
    return snapshot.docs
        .map((doc) => ContentItem.fromMap(doc.data(), doc.id, weekId, courseId))
        .toList();
  }

  // Get user progress for a course
  Future<UserProgress?> getUserProgress(String userId, String courseId) async {
    final doc = await _db
        .collection('progress')
        .doc(userId)
        .collection('courses')
        .doc(courseId)
        .get();
    if (!doc.exists) return null;
    return UserProgress.fromMap(doc.data()!, userId, courseId);
  }

  // Mark content as completed
  Future<void> markContentCompleted(
      String userId, String courseId, String contentId) async {
    await _db
        .collection('progress')
        .doc(userId)
        .collection('courses')
        .doc(courseId)
        .update({
      'completedContentIds': FieldValue.arrayUnion([contentId]),
      'lastAccessedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get quiz questions for a content item
  Future<List<QuizQuestion>> getQuizQuestions(String contentId) async {
    try {
      final quizSnapshot = await _db
          .collection('quizzes')
          .where('contentId', isEqualTo: contentId)
          .limit(1)
          .get();

      if (quizSnapshot.docs.isEmpty) return [];

      final quizId = quizSnapshot.docs.first.id;

      // Remove orderBy to avoid index requirement
      final questionsSnapshot = await _db
          .collection('quizzes')
          .doc(quizId)
          .collection('questions')
          .get();

      final questions = questionsSnapshot.docs
          .map((doc) => QuizQuestion.fromMap(doc.data(), doc.id))
          .toList();

      // Sort in Dart instead
      questions.sort((a, b) => a.order.compareTo(b.order));

      return questions;
    } catch (e) {
      return [];
    }
  }

// Save quiz score
  Future<void> saveQuizScore(
      String userId, String courseId, String quizId, int score) async {
    await _db
        .collection('progress')
        .doc(userId)
        .collection('courses')
        .doc(courseId)
        .update({
      'quizScores.$quizId': score,
      'lastAccessedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> getUserData(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    return doc.data();
  }
}
