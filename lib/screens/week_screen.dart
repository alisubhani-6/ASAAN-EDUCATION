import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/week.dart';
import '../models/course.dart';
import '../models/content_item.dart';
import '../models/user_progress.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../utils/colors.dart';
import '../services/download_service.dart';
import 'video_player_screen.dart';
import 'document_viewer_screen.dart';
import 'quiz_screen.dart';
import '../services/database_service.dart';

class WeekScreen extends StatefulWidget {
  final Week week;
  final Course course;
  final UserProgress? progress;

  const WeekScreen({
    super.key,
    required this.week,
    required this.course,
    required this.progress,
  });

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  List<ContentItem> _contents = [];
  bool _isLoading = true;
  late List<String> _completedIds;

  @override
  void initState() {
    super.initState();
    _completedIds = List.from(widget.progress?.completedContentIds ?? []);
    _loadContents();
  }

  Future<void> _loadContents() async {
    try {
      // Try Firestore first
      final contents =
          await _firestoreService.getContents(widget.course.id, widget.week.id);

      // Save to local DB for offline use
      final dbService = DatabaseService();
      for (final item in contents) {
        await dbService.saveContent(item);
      }

      if (!mounted) return;
      setState(() {
        _contents = contents;
        _isLoading = false;
      });
    } catch (e) {
      // Offline — load from SQLite
      final dbService = DatabaseService();
      final localContents =
          await dbService.getLocalContents(widget.course.id, widget.week.id);

      if (!mounted) return;
      setState(() {
        _contents = localContents;
        _isLoading = false;
      });
    }
  }

  Future<void> _markCompleted(ContentItem item) async {
    if (_completedIds.contains(item.id)) return;
    final userId = context.read<AuthService>().currentUser?.uid;
    if (userId == null) return;

    await _firestoreService.markContentCompleted(
        userId, widget.course.id, item.id);

    setState(() => _completedIds.add(item.id));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Marked as completed ✓'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 1),
      ),
    );
  }

  IconData _getContentIcon(ContentType type) {
    switch (type) {
      case ContentType.video:
        return Icons.play_circle_outline_rounded;
      case ContentType.document:
        return Icons.description_outlined;
      case ContentType.quiz:
        return Icons.quiz_outlined;
    }
  }

  Color _getContentColor(ContentType type) {
    switch (type) {
      case ContentType.video:
        return Colors.blue;
      case ContentType.document:
        return Colors.orange;
      case ContentType.quiz:
        return Colors.purple;
    }
  }

  String _getContentLabel(ContentType type) {
    switch (type) {
      case ContentType.video:
        return 'Video';
      case ContentType.document:
        return 'Document';
      case ContentType.quiz:
        return 'Quiz';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.week.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              widget.course.title,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _contents.isEmpty
              ? const Center(
                  child: Text(
                    'No content in this week yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : Column(
                  children: [
                    // Progress bar for this week
                    Container(
                      color: AppColors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_completedIds.where((id) => _contents.any((c) => c.id == id)).length} / ${_contents.length} completed',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${((_completedIds.where((id) => _contents.any((c) => c.id == id)).length / _contents.length) * 100).toInt()}%',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _contents.isEmpty
                                  ? 0
                                  : _completedIds
                                          .where((id) =>
                                              _contents.any((c) => c.id == id))
                                          .length /
                                      _contents.length,
                              minHeight: 6,
                              backgroundColor: AppColors.primaryLighter,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Content list
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _contents.length,
                        itemBuilder: (context, index) {
                          final item = _contents[index];
                          final isCompleted = _completedIds.contains(item.id);
                          return _buildContentTile(item, isCompleted, index);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildContentTile(ContentItem item, bool isCompleted, int index) {
    final color = _getContentColor(item.type);

    return GestureDetector(
      // ← ADD THIS WRAPPER
      onTap: () => _openContent(item), // ← THIS CALLS _openContent
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCompleted
                ? AppColors.primary.withOpacity(0.3)
                : Colors.transparent,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // Icon with tick
              Stack(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getContentIcon(item.type),
                      color: color,
                      size: 24,
                    ),
                  ),
                  if (isCompleted)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 10),

              // Title and subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isCompleted
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration:
                            isCompleted ? TextDecoration.lineThrough : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _getContentLabel(item.type),
                            style: TextStyle(
                              fontSize: 10,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (item.durationFormatted.isNotEmpty)
                          Text(
                            item.durationFormatted,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        if (item.fileSizeFormatted.isNotEmpty)
                          Text(
                            item.fileSizeFormatted,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 4),

              // Action buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Download button
                  Consumer<DownloadService>(
                    builder: (context, downloadService, _) {
                      final status = downloadService.getStatus(item.id);
                      final progress = downloadService.getProgress(item.id);

                      if (status == 'downloading') {
                        return SizedBox(
                          width: 32,
                          height: 32,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                              Text(
                                '${(progress * 100).toInt()}%',
                                style: const TextStyle(
                                  fontSize: 7,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      if (status == 'downloaded') {
                        return const Icon(
                          Icons.download_done_rounded,
                          color: AppColors.success,
                          size: 22,
                        );
                      }

                      if (status == 'failed') {
                        return GestureDetector(
                          onTap: () {
                            // Stop propagation to parent
                            downloadService.downloadContent(item);
                          },
                          behavior: HitTestBehavior.opaque,
                          child: const Icon(
                            Icons.error_outline_rounded,
                            color: Colors.red,
                            size: 22,
                          ),
                        );
                      }

                      return GestureDetector(
                        onTap: () {
                          downloadService.downloadContent(item);
                        },
                        behavior: HitTestBehavior.opaque,
                        child: const Icon(
                          Icons.download_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      );
                    },
                  ),

                  const SizedBox(width: 8),

                  // Complete button
                  GestureDetector(
                    onTap: isCompleted
                        ? null
                        : () {
                            _markCompleted(item);
                          },
                    behavior: HitTestBehavior.opaque,
                    child: Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.check_circle_outline_rounded,
                      color:
                          isCompleted ? AppColors.success : AppColors.textHint,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openContent(ContentItem item) async {
    final userId = context.read<AuthService>().currentUser?.uid;
    if (userId == null) return;

    if (item.type == ContentType.video) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(
            item: item,
            courseId: widget.course.id,
            userId: userId,
          ),
        ),
      );
    } else if (item.type == ContentType.document) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DocumentViewerScreen(
            item: item,
            courseId: widget.course.id,
            userId: userId,
          ),
        ),
      );
    } else if (item.type == ContentType.quiz) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuizScreen(
            item: item,
            courseId: widget.course.id,
            userId: userId,
          ),
        ),
      );
    }
  }
}
