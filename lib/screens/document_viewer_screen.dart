import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../utils/colors.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

class DocumentViewerScreen extends StatefulWidget {
  final ContentItem item;
  final String courseId;
  final String userId;

  const DocumentViewerScreen({
    super.key,
    required this.item,
    required this.courseId,
    required this.userId,
  });

  @override
  State<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  bool _isLoading = true;
  bool _isCompleted = false;
  String _textContent = '';
  final ScrollController _scrollController = ScrollController();

  final DatabaseService _dbService = DatabaseService();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _loadDocument();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Auto mark complete when scrolled to bottom
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 50) {
      _markAsCompleted();
    }
  }

  Future<void> _loadDocument() async {
    String content = '';

    // First check if item already has textContent
    if (widget.item.textContent.isNotEmpty) {
      content = widget.item.textContent;
    } else {
      // Try loading from local SQLite
      try {
        final localContents = await _dbService.getLocalContents(
            widget.courseId, widget.item.weekId);
        final localItem =
            localContents.where((c) => c.id == widget.item.id).firstOrNull;
        if (localItem != null && localItem.textContent.isNotEmpty) {
          content = localItem.textContent;
        }
      } catch (e) {
        // ignore
      }

      // If still empty try Firestore
      if (content.isEmpty) {
        try {
          final freshContents = await _firestoreService.getContents(
              widget.courseId, widget.item.weekId);
          final freshItem =
              freshContents.where((c) => c.id == widget.item.id).firstOrNull;
          if (freshItem != null && freshItem.textContent.isNotEmpty) {
            content = freshItem.textContent;
            // Save locally for offline
            await _dbService.saveContent(freshItem);
          }
        } catch (e) {
          // Offline and no local copy
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _textContent = content;
      _isLoading = false;
    });
  }

  Future<void> _markAsCompleted() async {
    if (_isCompleted) return;
    setState(() => _isCompleted = true);
    try {
      await _dbService.saveProgressLocally(
          widget.userId, widget.courseId, widget.item.id);
      await _dbService.updateContentCompleted(widget.item.id);
      await _firestoreService.markContentCompleted(
          widget.userId, widget.courseId, widget.item.id);
    } catch (e) {
      // Offline — will sync later
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Document completed! ✓'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.item.title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (!_isCompleted)
            TextButton.icon(
              onPressed: _markAsCompleted,
              icon: const Icon(Icons.check_rounded,
                  color: AppColors.primary, size: 18),
              label: const Text(
                'Done',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.check_circle_rounded,
                  color: AppColors.success),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                  color: AppColors.primary))
          : _textContent.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 64,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No content available',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Make sure you added textContent\nfield in Firestore for this document.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () {
                            setState(() => _isLoading = true);
                            _loadDocument();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Document title
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLighter,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.menu_book_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.item.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Document text content
                      Text(
                        _textContent,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textPrimary,
                          height: 1.8,
                          letterSpacing: 0.2,
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Complete button at bottom
                      if (!_isCompleted)
                        ElevatedButton.icon(
                          onPressed: _markAsCompleted,
                          icon: const Icon(
                              Icons.check_circle_outline_rounded),
                          label: const Text('Mark as Completed'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding:
                              const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    AppColors.success.withOpacity(0.3)),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  color: AppColors.success),
                              SizedBox(width: 8),
                              Text(
                                'Document Completed!',
                                style: TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }
}