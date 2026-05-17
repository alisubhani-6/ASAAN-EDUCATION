import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/course.dart';
import '../models/week.dart';
import '../models/content_item.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'edulearn.db');

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createTables,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
          CREATE TABLE IF NOT EXISTS quiz_questions (
            id TEXT PRIMARY KEY,
            contentId TEXT,
            questionText TEXT,
            options TEXT,
            correctIndex INTEGER,
            orderNum INTEGER
          )
        ''');
        }
        if (oldVersion < 3) {
          await db.execute(
              'ALTER TABLE contents ADD COLUMN textContent TEXT DEFAULT ""');
        }
        if (oldVersion < 4) {
          // Force create quiz_questions if still missing
          await db.execute('''
          CREATE TABLE IF NOT EXISTS quiz_questions (
            id TEXT PRIMARY KEY,
            contentId TEXT,
            questionText TEXT,
            options TEXT,
            correctIndex INTEGER,
            orderNum INTEGER
          )
        ''');
        }
      },
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Courses table
    await db.execute('''
    CREATE TABLE IF NOT EXISTS courses (
      id TEXT PRIMARY KEY,
      title TEXT,
      description TEXT,
      thumbnailUrl TEXT,
      instructorName TEXT,
      totalWeeks INTEGER,
      category TEXT,
      language TEXT,
      isPublished INTEGER
    )
  ''');

    // Weeks table
    await db.execute('''
    CREATE TABLE IF NOT EXISTS weeks (
      id TEXT PRIMARY KEY,
      courseId TEXT,
      weekNumber INTEGER,
      title TEXT
    )
  ''');

    // Content items table
    await db.execute('''
    CREATE TABLE IF NOT EXISTS contents (
      id TEXT PRIMARY KEY,
      weekId TEXT,
      courseId TEXT,
      title TEXT,
      type TEXT,
      orderNum INTEGER,
      fileUrl TEXT,
      fileSize INTEGER,
      duration INTEGER,
      isDownloaded INTEGER DEFAULT 0,
      isCompleted INTEGER DEFAULT 0,
      localPath TEXT,
      textContent TEXT DEFAULT ""
    )
  ''');

    // Progress table
    await db.execute('''
    CREATE TABLE IF NOT EXISTS progress (
      userId TEXT,
      courseId TEXT,
      contentId TEXT,
      completedAt TEXT,
      synced INTEGER DEFAULT 0,
      PRIMARY KEY (userId, courseId, contentId)
    )
  ''');

    // Download queue table
    await db.execute('''
    CREATE TABLE IF NOT EXISTS download_queue (
      id TEXT PRIMARY KEY,
      contentId TEXT,
      courseId TEXT,
      weekId TEXT,
      fileUrl TEXT,
      localPath TEXT,
      status TEXT DEFAULT 'pending',
      progress REAL DEFAULT 0,
      createdAt TEXT
    )
  ''');

    // Quiz questions table
    await db.execute('''
    CREATE TABLE IF NOT EXISTS quiz_questions (
      id TEXT PRIMARY KEY,
      contentId TEXT,
      questionText TEXT,
      options TEXT,
      correctIndex INTEGER,
      orderNum INTEGER
    )
  ''');
  }

  // ─── COURSES ───────────────────────────────────────────

  Future<void> saveCourse(Course course) async {
    final db = await database;
    await db.insert(
      'courses',
      {
        'id': course.id,
        'title': course.title,
        'description': course.description,
        'thumbnailUrl': course.thumbnailUrl,
        'instructorName': course.instructorName,
        'totalWeeks': course.totalWeeks,
        'category': course.category,
        'language': course.language,
        'isPublished': course.isPublished ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Course>> getLocalCourses() async {
    final db = await database;
    final maps = await db.query('courses');
    return maps
        .map((map) => Course(
              id: map['id'] as String,
              title: map['title'] as String,
              description: map['description'] as String,
              thumbnailUrl: map['thumbnailUrl'] as String,
              instructorName: map['instructorName'] as String,
              totalWeeks: map['totalWeeks'] as int,
              category: map['category'] as String,
              language: map['language'] as String,
              isPublished: (map['isPublished'] as int) == 1,
            ))
        .toList();
  }

  // ─── WEEKS ─────────────────────────────────────────────

  Future<void> saveWeek(Week week) async {
    final db = await database;
    await db.insert(
      'weeks',
      {
        'id': week.id,
        'courseId': week.courseId,
        'weekNumber': week.weekNumber,
        'title': week.title,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Week>> getLocalWeeks(String courseId) async {
    final db = await database;
    final maps = await db.query(
      'weeks',
      where: 'courseId = ?',
      whereArgs: [courseId],
      orderBy: 'weekNumber ASC',
    );
    return maps
        .map((map) => Week(
              id: map['id'] as String,
              courseId: map['courseId'] as String,
              weekNumber: map['weekNumber'] as int,
              title: map['title'] as String,
            ))
        .toList();
  }

  // ─── CONTENTS ──────────────────────────────────────────

  Future<void> saveContent(ContentItem item) async {
    final db = await database;
    await db.insert(
      'contents',
      {
        'id': item.id,
        'weekId': item.weekId,
        'courseId': item.courseId,
        'title': item.title,
        'type': item.type.name,
        'orderNum': item.order,
        'fileUrl': item.fileUrl,
        'fileSize': item.fileSize,
        'duration': item.duration,
        'isDownloaded': item.isDownloaded ? 1 : 0,
        'isCompleted': item.isCompleted ? 1 : 0,
        'localPath': item.localPath,
        'textContent': item.textContent, // ← ADD THIS
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ContentItem>> getLocalContents(
      String courseId, String weekId) async {
    final db = await database;
    final maps = await db.query(
      'contents',
      where: 'courseId = ? AND weekId = ?',
      whereArgs: [courseId, weekId],
      orderBy: 'orderNum ASC',
    );
    return maps
        .map((map) => ContentItem(
              id: map['id'] as String,
              weekId: map['weekId'] as String,
              courseId: map['courseId'] as String,
              title: map['title'] as String,
              type: ContentItem.parseType(map['type'] as String),
              order: map['orderNum'] as int,
              fileUrl: map['fileUrl'] as String,
              fileSize: map['fileSize'] as int,
              duration: map['duration'] as int,
              isDownloaded: (map['isDownloaded'] as int) == 1,
              isCompleted: (map['isCompleted'] as int) == 1,
              localPath: map['localPath'] as String?,
              textContent: map['textContent'] as String? ?? '', // ← ADD THIS
            ))
        .toList();
  }

  Future<void> updateContentDownloaded(
      String contentId, String localPath) async {
    final db = await database;
    await db.update(
      'contents',
      {'isDownloaded': 1, 'localPath': localPath},
      where: 'id = ?',
      whereArgs: [contentId],
    );
  }

  Future<void> updateContentCompleted(String contentId) async {
    final db = await database;
    await db.update(
      'contents',
      {'isCompleted': 1},
      where: 'id = ?',
      whereArgs: [contentId],
    );
  }

  // ─── PROGRESS ──────────────────────────────────────────

  Future<void> saveProgressLocally(
      String userId, String courseId, String contentId) async {
    final db = await database;
    await db.insert(
      'progress',
      {
        'userId': userId,
        'courseId': courseId,
        'contentId': contentId,
        'completedAt': DateTime.now().toIso8601String(),
        'synced': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Get progress not yet synced to Firestore
  Future<List<Map<String, dynamic>>> getUnsyncedProgress() async {
    final db = await database;
    return await db.query(
      'progress',
      where: 'synced = ?',
      whereArgs: [0],
    );
  }

  Future<void> markProgressSynced(
      String userId, String courseId, String contentId) async {
    final db = await database;
    await db.update(
      'progress',
      {'synced': 1},
      where: 'userId = ? AND courseId = ? AND contentId = ?',
      whereArgs: [userId, courseId, contentId],
    );
  }

  Future<List<String>> getCompletedContentIds(
      String userId, String courseId) async {
    final db = await database;
    final maps = await db.query(
      'progress',
      columns: ['contentId'],
      where: 'userId = ? AND courseId = ?',
      whereArgs: [userId, courseId],
    );
    return maps.map((m) => m['contentId'] as String).toList();
  }

  // Save quiz questions locally
  Future<void> saveQuizQuestions(
      String contentId, List<Map<String, dynamic>> questions) async {
    final db = await database;

    // Delete old questions first
    await db.delete(
      'quiz_questions',
      where: 'contentId = ?',
      whereArgs: [contentId],
    );

    // Insert new questions
    for (final q in questions) {
      await db.insert(
        'quiz_questions',
        {
          'id': q['id'],
          'contentId': contentId,
          'questionText': q['questionText'],
          'options': q['options'].join('||'), // store as string
          'correctIndex': q['correctIndex'],
          'orderNum': q['order'],
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

// Load quiz questions locally
  Future<List<Map<String, dynamic>>> getLocalQuizQuestions(
      String contentId) async {
    final db = await database;
    final maps = await db.query(
      'quiz_questions',
      where: 'contentId = ?',
      whereArgs: [contentId],
      orderBy: 'orderNum ASC',
    );
    return maps
        .map((m) => {
              'id': m['id'],
              'questionText': m['questionText'],
              'options': (m['options'] as String).split('||'),
              'correctIndex': m['correctIndex'],
              'order': m['orderNum'],
            })
        .toList();
  }

// Check if quiz is downloaded
  Future<bool> isQuizDownloaded(String contentId) async {
    final db = await database;
    final result = await db.query(
      'quiz_questions',
      where: 'contentId = ?',
      whereArgs: [contentId],
      limit: 1,
    );
    return result.isNotEmpty;
  }
}
