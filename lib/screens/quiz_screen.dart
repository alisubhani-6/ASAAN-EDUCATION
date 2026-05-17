import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../models/quiz_question.dart';
import '../services/firestore_service.dart';
import '../services/database_service.dart';
import '../utils/colors.dart';
import '../services/database_service.dart';
final DatabaseService _dbService = DatabaseService();

class QuizScreen extends StatefulWidget {
  final ContentItem item;
  final String courseId;
  final String userId;
  

  const QuizScreen({
    super.key,
    required this.item,
    required this.courseId,
    required this.userId,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final DatabaseService _dbService = DatabaseService();

  List<QuizQuestion> _questions = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  int? _selectedAnswer;
  bool _isAnswered = false;
  int _score = 0;
  bool _isFinished = false;
  List<int?> _userAnswers = [];

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    try {
      // Try local first (offline)
      final localQuestions =
          await _dbService.getLocalQuizQuestions(widget.item.id);

      if (localQuestions.isNotEmpty) {
        // Load from SQLite
        final questions = localQuestions
            .map((q) => QuizQuestion.fromMap(
                q as Map<String, dynamic>, q['id'] as String))
            .toList();
        if (!mounted) return;
        setState(() {
          _questions = questions;
          _userAnswers = List.filled(questions.length, null);
          _isLoading = false;
        });
        return;
      }

      // If not downloaded, try Firestore (online)
      final questions =
          await _firestoreService.getQuizQuestions(widget.item.id);

      if (!mounted) return;

      if (questions.isEmpty) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _questions = questions;
        _userAnswers = List.filled(questions.length, null);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _selectAnswer(int index) {
    if (_isAnswered) return;
    setState(() {
      _selectedAnswer = index;
      _isAnswered = true;
      _userAnswers[_currentIndex] = index;
      if (index == _questions[_currentIndex].correctIndex) {
        _score++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = null;
        _isAnswered = false;
      });
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    setState(() => _isFinished = true);

    final percentage = (_score / _questions.length * 100).round();

    try {
      // Save progress locally
      await _dbService.saveProgressLocally(
        widget.userId,
        widget.courseId,
        widget.item.id,
      );
      await _dbService.updateContentCompleted(widget.item.id);

      // Sync to Firestore
      await _firestoreService.markContentCompleted(
        widget.userId,
        widget.courseId,
        widget.item.id,
      );
      await _firestoreService.saveQuizScore(
        widget.userId,
        widget.courseId,
        widget.item.id,
        percentage,
      );
    } catch (e) {
      // Offline — will sync later
    }
  }

  Color _getOptionColor(int index) {
    if (!_isAnswered) return AppColors.white;
    final correct = _questions[_currentIndex].correctIndex;
    if (index == correct) return AppColors.success;
    if (index == _selectedAnswer && index != correct) return AppColors.error;
    return AppColors.white;
  }

  Color _getOptionTextColor(int index) {
    if (!_isAnswered) return AppColors.textPrimary;
    final correct = _questions[_currentIndex].correctIndex;
    if (index == correct) return Colors.white;
    if (index == _selectedAnswer && index != correct) return Colors.white;
    return AppColors.textSecondary;
  }

  IconData? _getOptionIcon(int index) {
    if (!_isAnswered) return null;
    final correct = _questions[_currentIndex].correctIndex;
    if (index == correct) return Icons.check_circle_rounded;
    if (index == _selectedAnswer && index != correct)
      return Icons.cancel_rounded;
    return null;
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
        title: Text(
          widget.item.title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          if (!_isFinished && !_isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_currentIndex + 1}/${_questions.length}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _questions.isEmpty
              ? const Center(
                  child: Text(
                    'No questions available.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : _isFinished
                  ? _buildResultScreen()
                  : _buildQuizScreen(),
    );
  }

  Widget _buildQuizScreen() {
    final question = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return Column(
      children: [
        // Progress bar
        LinearProgressIndicator(
          value: progress,
          minHeight: 4,
          backgroundColor: AppColors.primaryLighter,
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // Question number tag
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLighter,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Question ${_currentIndex + 1} of ${_questions.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Question text
                Text(
                  question.questionText,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 32),

                // Answer options
                ...List.generate(question.options.length, (index) {
                  final optionColor = _getOptionColor(index);
                  final textColor = _getOptionTextColor(index);
                  final icon = _getOptionIcon(index);

                  return GestureDetector(
                    onTap: () => _selectAnswer(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: optionColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _isAnswered
                              ? optionColor
                              : (_selectedAnswer == index
                                  ? AppColors.primary
                                  : AppColors.divider),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Option letter circle
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: _isAnswered
                                  ? Colors.white24
                                  : AppColors.primaryLighter,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                String.fromCharCode(65 + index),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _isAnswered
                                      ? Colors.white
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 14),

                          // Option text
                          Expanded(
                            child: Text(
                              question.options[index],
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ),

                          // Correct/wrong icon
                          if (icon != null)
                            Icon(icon, color: Colors.white, size: 22),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 16),

                // Explanation after answer
                if (_isAnswered)
                  AnimatedOpacity(
                    opacity: _isAnswered ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _selectedAnswer == question.correctIndex
                            ? AppColors.success.withOpacity(0.1)
                            : AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedAnswer == question.correctIndex
                              ? AppColors.success.withOpacity(0.3)
                              : AppColors.error.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _selectedAnswer == question.correctIndex
                                ? Icons.check_circle_rounded
                                : Icons.info_rounded,
                            color: _selectedAnswer == question.correctIndex
                                ? AppColors.success
                                : AppColors.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _selectedAnswer == question.correctIndex
                                  ? 'Correct! Well done! 🎉'
                                  : 'Incorrect. The correct answer is: ${question.options[question.correctIndex]}',
                              style: TextStyle(
                                fontSize: 14,
                                color: _selectedAnswer == question.correctIndex
                                    ? AppColors.success
                                    : AppColors.error,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Next button
        if (_isAnswered)
          Padding(
            padding: const EdgeInsets.all(20),
            child: ElevatedButton(
              onPressed: _nextQuestion,
              child: Text(
                _currentIndex < _questions.length - 1
                    ? 'Next Question →'
                    : 'Finish Quiz',
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildResultScreen() {
    final percentage = (_score / _questions.length * 100).round();
    final passed = percentage >= 60;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Result icon
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: passed
                  ? AppColors.success.withOpacity(0.1)
                  : AppColors.error.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              passed ? Icons.emoji_events_rounded : Icons.refresh_rounded,
              size: 64,
              color: passed ? AppColors.success : AppColors.error,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            passed ? 'Great Job! 🎉' : 'Keep Trying! 💪',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            passed
                ? 'You passed the quiz!'
                : 'You need 60% to pass. Try again!',
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 32),

          // Score card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Score percentage
                Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    color: passed ? AppColors.success : AppColors.error,
                  ),
                ),

                Text(
                  '$_score out of ${_questions.length} correct',
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 20),

                // Question review
                ...List.generate(_questions.length, (index) {
                  final q = _questions[index];
                  final userAnswer = _userAnswers[index];
                  final isCorrect = userAnswer == q.correctIndex;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isCorrect
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color:
                              isCorrect ? AppColors.success : AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                q.questionText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (!isCorrect) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Correct: ${q.options[q.correctIndex]}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.success,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Buttons
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Course'),
          ),

          const SizedBox(height: 12),

          if (!passed)
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _currentIndex = 0;
                  _selectedAnswer = null;
                  _isAnswered = false;
                  _score = 0;
                  _isFinished = false;
                  _userAnswers = List.filled(_questions.length, null);
                });
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(color: AppColors.primary),
              ),
            ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
