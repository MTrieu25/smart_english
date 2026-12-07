import 'dart:math';
import 'package:flutter/material.dart';
import '../models/vocabulary_word.dart';
import '../services/vocabulary_storage.dart';
import '../services/progress_storage.dart';

class QuizPage extends StatefulWidget {
  const QuizPage({super.key});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  List<VocabularyWord> _words = [];
  List<VocabularyWord> _questions = [];
  List<String> _options = [];

  int _currentIndex = 0;
  int _score = 0;

  String? _selectedAnswer;

  bool _isLoading = true;
  bool _isAnswered = false;
  bool _isFinished = false;

  VocabularyWord get _currentWord => _questions[_currentIndex];

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  Future<void> _loadWords() async {
    try {
      final words = await VocabularyStorage.getWords();

      if (!mounted) return;

      setState(() {
        _words = words;
        _isLoading = false;
      });

      if (_words.length >= 2) {
        _startQuiz();
      }
    } catch (e) {
      debugPrint('LỖI TẢI TỪ VỰNG CHO QUIZ: $e');

      if (!mounted) return;

      setState(() {
        _words = [];
        _isLoading = false;
      });
    }
  }

  void _startQuiz() {
    if (_words.length < 2) return;

    _questions = List<VocabularyWord>.from(_words)
      ..shuffle(Random());

    // Mỗi lượt tối đa 10 câu.
    _questions = _questions.take(10).toList();

    _currentIndex = 0;
    _score = 0;
    _selectedAnswer = null;
    _isAnswered = false;
    _isFinished = false;

    _prepareOptions();

    setState(() {});
  }

  void _prepareOptions() {
    final correctAnswer = _currentWord.translation.trim();

    final otherOptions = _words
        .where((word) => word.word != _currentWord.word)
        .map((word) => word.translation.trim())
        .where((text) =>
    text.isNotEmpty && text != correctAnswer)
        .toSet()
        .toList();

    otherOptions.shuffle(Random());

    _options = [
      correctAnswer,
      ...otherOptions.take(3),
    ]..shuffle(Random());
  }

  void _selectAnswer(String answer) {
    if (_isAnswered) return;

    setState(() {
      _selectedAnswer = answer;
      _isAnswered = true;

      if (answer == _currentWord.translation.trim()) {
        _score++;
      }
    });
  }

  Future<void> _nextQuestion() async {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = null;
        _isAnswered = false;
        _prepareOptions();
      });
    } else {
      // Chỉ lưu kết quả một lần khi hoàn thành lượt kiểm tra.
      setState(() {
        _isFinished = true;
      });

      try {
        await ProgressStorage.saveQuizResult(
          score: _score,
          total: _questions.length,
        );
      } catch (e) {
        debugPrint('LỖI LƯU KẾT QUẢ KIỂM TRA: $e');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Chưa lưu được kết quả. Em hãy thử lại sau nhé.',
              ),
            ),
          );
        }
      }
    }
  }

  Color _optionColor(String option) {
    if (!_isAnswered) {
      return Colors.white;
    }

    if (option == _currentWord.translation.trim()) {
      return Colors.green.shade50;
    }

    if (option == _selectedAnswer) {
      return Colors.red.shade50;
    }

    return Colors.white;
  }

  Color _optionBorderColor(String option) {
    if (!_isAnswered) {
      return Colors.grey.shade300;
    }

    if (option == _currentWord.translation.trim()) {
      return Colors.green;
    }

    if (option == _selectedAnswer) {
      return Colors.red;
    }

    return Colors.grey.shade300;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.menu_book_rounded,
              size: 80,
              color: Colors.blue.shade200,
            ),
            const SizedBox(height: 20),
            const Text(
              'Chưa đủ từ vựng!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Em hãy lưu ít nhất 2 từ trong từ điển '
                  'để bắt đầu làm bài kiểm tra nhé.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    final percentage =
    (_score / _questions.length * 100).round();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              percentage >= 70
                  ? Icons.emoji_events_rounded
                  : Icons.school_rounded,
              size: 90,
              color: Colors.amber,
            ),
            const SizedBox(height: 20),
            const Text(
              'Hoàn thành bài kiểm tra!',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              '$_score / ${_questions.length}',
              style: const TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            Text(
              'Đạt $percentage%',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              percentage >= 70
                  ? 'Xuất sắc! Em làm rất tốt!'
                  : 'Cố gắng ôn tập thêm nhé!',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _startQuiz,
                icon: const Icon(Icons.refresh),
                label: const Text('Làm lại bài kiểm tra'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuiz() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Câu ${_currentIndex + 1}/${_questions.length}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Điểm: $_score',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          LinearProgressIndicator(
            value: (_currentIndex + 1) / _questions.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.grey.shade200,
            color: Colors.blue,
          ),

          const SizedBox(height: 30),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: 35,
              horizontal: 20,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1976D2),
                  Color(0xFF42A5F5),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Text(
                  'CHỌN NGHĨA TIẾNG VIỆT',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _currentWord.word,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_currentWord.phonetic.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    _currentWord.phonetic,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Đáp án của em là:',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          ..._options.asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => _selectAnswer(option),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: _optionColor(option),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _optionBorderColor(option),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.blue.shade50,
                        child: Text(
                          String.fromCharCode(65 + index),
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          option,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (_isAnswered &&
                          option == _currentWord.translation.trim())
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                        ),
                      if (_isAnswered &&
                          option == _selectedAnswer &&
                          option != _currentWord.translation.trim())
                        const Icon(
                          Icons.cancel,
                          color: Colors.red,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),

          if (_isAnswered) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: _selectedAnswer ==
                    _currentWord.translation.trim()
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _selectedAnswer ==
                    _currentWord.translation.trim()
                    ? 'Chính xác! Em làm tốt lắm.'
                    : 'Chưa chính xác! Đáp án đúng là: '
                    '${_currentWord.translation}',
                style: TextStyle(
                  color: _selectedAnswer ==
                      _currentWord.translation.trim()
                      ? Colors.green.shade800
                      : Colors.red.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _nextQuestion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
                child: Text(
                  _currentIndex == _questions.length - 1
                      ? 'Xem kết quả'
                      : 'Câu tiếp theo',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Kiểm tra từ vựng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade800,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _words.length < 2
          ? _buildEmptyState()
          : _isFinished
          ? _buildResult()
          : _buildQuiz(),
    );
  }
}
