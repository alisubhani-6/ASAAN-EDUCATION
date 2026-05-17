import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../models/content_item.dart';
import '../services/download_service.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../utils/colors.dart';
import 'package:provider/provider.dart';

class VideoPlayerScreen extends StatefulWidget {
  final ContentItem item;
  final String courseId;
  final String userId;

  const VideoPlayerScreen({
    super.key,
    required this.item,
    required this.courseId,
    required this.userId,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isCompleted = false;
  bool _showControls = true;
  bool _isFullscreen = false;

  final DatabaseService _dbService = DatabaseService();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      final downloadService = context.read<DownloadService>();
      final localPath = await downloadService.getLocalFilePath(widget.item);

      VideoPlayerController controller;

      if (localPath != null) {
        controller = VideoPlayerController.file(File(localPath));
      } else {
        controller = VideoPlayerController.networkUrl(
          Uri.parse(widget.item.fileUrl),
        );
      }

      _controller = controller;
      await _controller!.initialize();

      if (!mounted) return;

      _controller!.addListener(_onVideoProgress);
      _controller!.play();

      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);

      setState(() => _isLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  void _onVideoProgress() {
    if (_controller == null) return;
    // Rebuild UI to update timer
    if (mounted) setState(() {});

    final position = _controller!.value.position;
    final duration = _controller!.value.duration;

    if (duration.inSeconds > 0 &&
        position.inSeconds / duration.inSeconds >= 0.9 &&
        !_isCompleted) {
      _markAsCompleted();
    }
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _controller!.value.isPlaying) {
          setState(() => _showControls = false);
        }
      });
    }
  }

  void _togglePlayPause() {
    setState(() {
      _controller!.value.isPlaying
          ? _controller!.pause()
          : _controller!.play();
    });
  }

  void _seekTo(double value) {
    final duration = _controller!.value.duration;
    final position = Duration(
      milliseconds: (value * duration.inMilliseconds).round(),
    );
    _controller!.seekTo(position);
  }

  void _toggleFullscreen() {
    setState(() => _isFullscreen = !_isFullscreen);
    if (_isFullscreen) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _markAsCompleted() async {
    if (_isCompleted) return;
    setState(() => _isCompleted = true);

    try {
      await _dbService.saveProgressLocally(
        widget.userId,
        widget.courseId,
        widget.item.id,
      );
      await _dbService.updateContentCompleted(widget.item.id);
      await _firestoreService.markContentCompleted(
        widget.userId,
        widget.courseId,
        widget.item.id,
      );
    } catch (e) {
      // Offline — will sync later
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Video completed! ✓'),
        backgroundColor: AppColors.success,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.removeListener(_onVideoProgress);
    _controller?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Loading video...',
                      style: TextStyle(color: Colors.white70)),
                ],
              ),
            )
          : _hasError
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: Colors.red, size: 64),
                      const SizedBox(height: 16),
                      const Text(
                        'Could not load video.\nPlease download it first.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                )
              : SafeArea(
                  child: Column(
                    children: [
                      // Video area
                      Expanded(
                        child: GestureDetector(
                          onTap: _toggleControls,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Video
                              AspectRatio(
                                aspectRatio:
                                    _controller!.value.aspectRatio,
                                child: VideoPlayer(_controller!),
                              ),

                              // Controls overlay
                              if (_showControls)
                                Container(
                                  color: Colors.black45,
                                  child: Column(
                                    children: [
                                      // Top bar
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        child: Row(
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.arrow_back_ios_rounded,
                                                color: Colors.white,
                                              ),
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                            ),
                                            Expanded(
                                              child: Text(
                                                widget.item.title,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (_isCompleted)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: AppColors.success,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12),
                                                ),
                                                child: const Text(
                                                  '✓ Done',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight:
                                                        FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),

                                      // Center play/pause
                                      Expanded(
                                        child: Center(
                                          child: IconButton(
                                            iconSize: 64,
                                            icon: Icon(
                                              _controller!.value.isPlaying
                                                  ? Icons.pause_circle_rounded
                                                  : Icons
                                                      .play_circle_rounded,
                                              color: Colors.white,
                                            ),
                                            onPressed: _togglePlayPause,
                                          ),
                                        ),
                                      ),

                                      // Bottom controls
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 8),
                                        child: Column(
                                          children: [
                                            // Progress slider
                                            ValueListenableBuilder(
                                              valueListenable: _controller!,
                                              builder: (context, value, _) {
                                                final position =
                                                    value.position;
                                                final duration =
                                                    value.duration;
                                                final progress = duration
                                                            .inMilliseconds >
                                                        0
                                                    ? position
                                                            .inMilliseconds /
                                                        duration
                                                            .inMilliseconds
                                                    : 0.0;

                                                return Column(
                                                  children: [
                                                    SliderTheme(
                                                      data: SliderTheme.of(
                                                              context)
                                                          .copyWith(
                                                        activeTrackColor:
                                                            AppColors.primary,
                                                        inactiveTrackColor:
                                                            Colors.white24,
                                                        thumbColor:
                                                            AppColors.primary,
                                                        thumbShape:
                                                            const RoundSliderThumbShape(
                                                                enabledThumbRadius:
                                                                    8),
                                                        trackHeight: 3,
                                                        overlayShape:
                                                            const RoundSliderOverlayShape(
                                                                overlayRadius:
                                                                    16),
                                                      ),
                                                      child: Slider(
                                                        value: progress
                                                            .clamp(0.0, 1.0),
                                                        onChanged: _seekTo,
                                                      ),
                                                    ),

                                                    // Time labels
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(
                                                          _formatDuration(
                                                              position),
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                        Text(
                                                          _formatDuration(
                                                              duration),
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                );
                                              },
                                            ),

                                            // Bottom buttons row
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                // Skip back 10s
                                                IconButton(
                                                  icon: const Icon(
                                                    Icons.replay_10_rounded,
                                                    color: Colors.white,
                                                  ),
                                                  onPressed: () {
                                                    final pos = _controller!
                                                            .value.position -
                                                        const Duration(
                                                            seconds: 10);
                                                    _controller!.seekTo(pos);
                                                  },
                                                ),

                                                // Play/pause
                                                IconButton(
                                                  icon: Icon(
                                                    _controller!.value
                                                            .isPlaying
                                                        ? Icons.pause_rounded
                                                        : Icons.play_arrow_rounded,
                                                    color: Colors.white,
                                                    size: 32,
                                                  ),
                                                  onPressed: _togglePlayPause,
                                                ),

                                                // Skip forward 10s
                                                IconButton(
                                                  icon: const Icon(
                                                    Icons.forward_10_rounded,
                                                    color: Colors.white,
                                                  ),
                                                  onPressed: () {
                                                    final pos = _controller!
                                                            .value.position +
                                                        const Duration(
                                                            seconds: 10);
                                                    _controller!.seekTo(pos);
                                                  },
                                                ),

                                                // Fullscreen
                                                IconButton(
                                                  icon: Icon(
                                                    _isFullscreen
                                                        ? Icons
                                                            .fullscreen_exit_rounded
                                                        : Icons
                                                            .fullscreen_rounded,
                                                    color: Colors.white,
                                                  ),
                                                  onPressed: _toggleFullscreen,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Info bar
                      Container(
                        color: const Color(0xFF1A1A1A),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.item.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.access_time_rounded,
                                    size: 14, color: Colors.white54),
                                const SizedBox(width: 4),
                                Text(
                                  widget.item.durationFormatted,
                                  style: const TextStyle(
                                      color: Colors.white54, fontSize: 13),
                                ),
                                const SizedBox(width: 16),
                                const Icon(Icons.storage_rounded,
                                    size: 14, color: Colors.white54),
                                const SizedBox(width: 4),
                                Text(
                                  widget.item.fileSizeFormatted,
                                  style: const TextStyle(
                                      color: Colors.white54, fontSize: 13),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (!_isCompleted)
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _markAsCompleted,
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: AppColors.primary,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Mark as completed',
                                    style:
                                        TextStyle(color: AppColors.primary),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppColors.primary),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              )
                            else
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: AppColors.success
                                          .withOpacity(0.4)),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.check_circle_rounded,
                                        color: AppColors.success, size: 18),
                                    SizedBox(width: 8),
                                    Text(
                                      'Video Completed!',
                                      style: TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}