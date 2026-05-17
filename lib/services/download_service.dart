import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../models/week.dart';
import '../models/course.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../models/quiz_question.dart';

class DownloadService extends ChangeNotifier {
  final Dio _dio = Dio();
  final DatabaseService _dbService = DatabaseService();
  final FirestoreService _firestoreService = FirestoreService();

  // Track download progress for each content item
  // contentId → progress (0.0 to 1.0)
  final Map<String, double> _downloadProgress = {};

  // Track download status
  // contentId → status ('downloading', 'downloaded', 'failed')
  final Map<String, String> _downloadStatus = {};

  double getProgress(String contentId) => _downloadProgress[contentId] ?? 0.0;

  String getStatus(String contentId) =>
      _downloadStatus[contentId] ?? 'not_downloaded';

  bool isDownloading(String contentId) =>
      _downloadStatus[contentId] == 'downloading';

  bool isDownloaded(String contentId) =>
      _downloadStatus[contentId] == 'downloaded';

  // Get local storage directory for downloads
  Future<String> _getDownloadDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final downloadDir = Directory('${dir.path}/downloads');
    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }
    return downloadDir.path;
  }

  // Get local file path for a content item
  Future<String> _getLocalPath(ContentItem item) async {
    final dir = await _getDownloadDir();
    final extension = _getExtension(item.type);
    return '$dir/${item.courseId}_${item.weekId}_${item.id}$extension';
  }

  String _getExtension(ContentType type) {
    switch (type) {
      case ContentType.video:
        return '.mp4';
      case ContentType.document:
        return '.pdf';
      case ContentType.quiz:
        return '.json';
    }
  }

  // Check if a file is already downloaded
  Future<bool> checkIfDownloaded(ContentItem item) async {
    if (item.type == ContentType.quiz) {
      final downloaded = await _dbService.isQuizDownloaded(item.id);
      if (downloaded) {
        _downloadStatus[item.id] = 'downloaded';
        notifyListeners();
      }
      return downloaded;
    }

    final localPath = await _getLocalPath(item);
    final file = File(localPath);
    final exists = await file.exists();
    if (exists) {
      _downloadStatus[item.id] = 'downloaded';
      notifyListeners();
    }
    return exists;
  }

  // Download a single content item
  Future<void> downloadContent(ContentItem item) async {
    // Handle quiz differently
    if (item.type == ContentType.quiz) {
      await downloadQuiz(item);
      return;
    }

    // Handle text document — already in Firestore, just save locally
    if (item.type == ContentType.document && item.textContent.isNotEmpty) {
      _downloadStatus[item.id] = 'downloading';
      _downloadProgress[item.id] = 0.5;
      notifyListeners();

      await _dbService.saveContent(item);

      _downloadStatus[item.id] = 'downloaded';
      _downloadProgress[item.id] = 1.0;
      notifyListeners();
      return;
    }

    if (isDownloading(item.id)) return;

    final localPath = await _getLocalPath(item);

    // Check if already exists on disk
    if (await File(localPath).exists()) {
      _downloadStatus[item.id] = 'downloaded';
      await _dbService.updateContentDownloaded(item.id, localPath);
      notifyListeners();
      return;
    }

    try {
      _downloadStatus[item.id] = 'downloading';
      _downloadProgress[item.id] = 0.0;
      notifyListeners();

      // Configure Dio with headers and redirects
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(minutes: 5),
        followRedirects: true,
        maxRedirects: 5,
        headers: {
          'User-Agent': 'Mozilla/5.0',
          'Accept': '*/*',
        },
      ));

      await dio.download(
        item.fileUrl,
        localPath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            _downloadProgress[item.id] = received / total;
            notifyListeners();
          } else {
            // Unknown total — show indeterminate
            _downloadProgress[item.id] = 0.5;
            notifyListeners();
          }
        },
      );

      // Verify file was actually downloaded
      final file = File(localPath);
      if (!await file.exists() || await file.length() < 100) {
        throw Exception('File download failed or empty');
      }

      // Update local database
      await _dbService.updateContentDownloaded(item.id, localPath);
      await _dbService.saveContent(item);

      _downloadStatus[item.id] = 'downloaded';
      _downloadProgress[item.id] = 1.0;
      notifyListeners();
    } catch (e) {
      _downloadStatus[item.id] = 'failed';
      _downloadProgress[item.id] = 0.0;
      notifyListeners();

      // Delete partial file if exists
      final file = File(localPath);
      if (await file.exists()) await file.delete();
    }
  }

  // Download all contents of a week
  Future<void> downloadWeek({
    required String courseId,
    required Week week,
    required List<ContentItem> contents,
  }) async {
    // Save week to local DB first
    await _dbService.saveWeek(week);

    // Download each content item one by one
    for (final item in contents) {
      await _dbService.saveContent(item);
      await downloadContent(item);
    }
  }

  // Download entire course
  Future<void> downloadCourse({
    required Course course,
    required String userId,
  }) async {
    // Save course to local DB
    await _dbService.saveCourse(course);

    // Get all weeks from Firestore
    final weeks = await _firestoreService.getWeeks(course.id);

    for (final week in weeks) {
      // Save week locally
      await _dbService.saveWeek(week);

      // Get all contents of this week
      final contents = await _firestoreService.getContents(course.id, week.id);

      // Download each content
      for (final item in contents) {
        await _dbService.saveContent(item);
        await downloadContent(item);
      }
    }
  }

  // Get local path for a downloaded item
  Future<String?> getLocalFilePath(ContentItem item) async {
    final localPath = await _getLocalPath(item);
    if (await File(localPath).exists()) return localPath;
    return null;
  }

  // Delete a downloaded file
  Future<void> deleteDownload(ContentItem item) async {
    final localPath = await _getLocalPath(item);
    final file = File(localPath);
    if (await file.exists()) await file.delete();

    _downloadStatus[item.id] = 'not_downloaded';
    _downloadProgress[item.id] = 0.0;
    notifyListeners();
  }

  // Get total downloaded size for a course
  Future<String> getCourseDownloadedSize(String courseId) async {
    final dir = await _getDownloadDir();
    final directory = Directory(dir);
    int totalBytes = 0;

    await for (final file in directory.list()) {
      if (file.path.contains(courseId)) {
        final fileSize = await File(file.path).length();
        totalBytes += fileSize;
      }
    }

    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // Download quiz questions to SQLite
  Future<void> downloadQuiz(ContentItem item) async {
    if (isDownloading(item.id)) return;

    try {
      _downloadStatus[item.id] = 'downloading';
      _downloadProgress[item.id] = 0.0;
      notifyListeners();

      // Fetch questions from Firestore
      final questions = await _firestoreService.getQuizQuestions(item.id);

      if (questions.isEmpty) {
        _downloadStatus[item.id] = 'failed';
        notifyListeners();
        return;
      }

      _downloadProgress[item.id] = 0.5;
      notifyListeners();

      // Save to SQLite
      await _dbService.saveQuizQuestions(
        item.id,
        questions
            .map((q) => {
                  'id': q.id,
                  'questionText': q.questionText,
                  'options': q.options,
                  'correctIndex': q.correctIndex,
                  'order': q.order,
                })
            .toList(),
      );

      await _dbService.saveContent(item);

      _downloadStatus[item.id] = 'downloaded';
      _downloadProgress[item.id] = 1.0;
      notifyListeners();
    } catch (e) {
      _downloadStatus[item.id] = 'failed';
      _downloadProgress[item.id] = 0.0;
      notifyListeners();
    }
  }
}
