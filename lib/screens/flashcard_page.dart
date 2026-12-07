
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/vocabulary_word.dart';
import '../services/vocabulary_storage.dart';
import '../services/progress_storage.dart';

class FlashcardPage extends StatefulWidget {
  const FlashcardPage({super.key});

  @override
  State<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends State<FlashcardPage> {
  List<VocabularyWord> _words = [];

  int _currentIndex = 0;

  bool _showAnswer = false;
  bool _isLoading = true;
  bool _isSavingRemembered = false;
  Set<String> _rememberedWords = {};

  static const Color primaryColor = Color(0xFF2563EB);

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  // =====================================
  // TẢI TỪ VỰNG
  // =====================================

  Future<void> _loadWords() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final words = await VocabularyStorage.getWords();
      final remembered = await ProgressStorage.getRememberedWords();

      if (!mounted) return;

      setState(() {
        _words = words;
        _rememberedWords = remembered
            .map((item) => item.trim().toLowerCase())
            .toSet();
        _currentIndex = 0;
        _showAnswer = false;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('LỖI TẢI FLASHCARD: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Không thể tải bộ từ vựng.');
    }
  }

  // =====================================
  // LẤY THẺ HIỆN TẠI
  // =====================================

  VocabularyWord get _currentWord {
    return _words[_currentIndex];
  }

  // =====================================
  // LẬT THẺ
  // =====================================

  void _flipCard() {
    setState(() {
      _showAnswer = !_showAnswer;
    });
  }

  // =====================================
  // THẺ TIẾP THEO
  // =====================================

  void _nextCard() {
    if (_currentIndex < _words.length - 1) {
      setState(() {
        _currentIndex++;
        _showAnswer = false;
      });
    } else {
      _showMessage('Em đã xem hết bộ từ vựng rồi!');
    }
  }

  // =====================================
  // THẺ TRƯỚC
  // =====================================

  void _previousCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _showAnswer = false;
      });
    }
  }

  // =====================================
  // XÁO TRỘN TỪ VỰNG
  // =====================================

  void _shuffleCards() {
    if (_words.length < 2) {
      _showMessage('Cần ít nhất 2 từ để xáo trộn.');
      return;
    }

    final shuffledWords = List<VocabularyWord>.from(_words);
    shuffledWords.shuffle(Random());

    setState(() {
      _words = shuffledWords;
      _currentIndex = 0;
      _showAnswer = false;
    });

    _showMessage('Đã xáo trộn bộ thẻ học!');
  }

  // Kiểm tra từ hiện tại đã được ghi nhớ hay chưa.
  bool get _currentWordIsRemembered {
    if (_words.isEmpty) return false;
    return _rememberedWords.contains(_currentWord.word.trim().toLowerCase());
  }

  // Lưu trạng thái ghi nhớ và tránh đếm trùng.
  Future<void> _toggleRemembered() async {
    if (_words.isEmpty || _isSavingRemembered) return;

    final word = _currentWord.word.trim();
    final key = word.toLowerCase();

    setState(() => _isSavingRemembered = true);
    try {
      if (_rememberedWords.contains(key)) {
        await ProgressStorage.unmarkWordRemembered(word);
        if (!mounted) return;
        setState(() => _rememberedWords.remove(key));
        _showMessage('Đã bỏ đánh dấu ghi nhớ từ "$word".');
      } else {
        final added = await ProgressStorage.markWordRemembered(word);
        if (!mounted) return;
        setState(() => _rememberedWords.add(key));
        _showMessage(
          added
              ? 'Đã ghi nhận từ "$word"! Giỏi lắm 🎉'
              : 'Từ này đã được ghi nhớ trước đó rồi.',
        );
      }
    } catch (e) {
      debugPrint('LỖI LƯU TỪ ĐÃ GHI NHỚ: $e');
      if (mounted) _showMessage('Không thể lưu trạng thái ghi nhớ.');
    } finally {
      if (mounted) setState(() => _isSavingRemembered = false);
    }
  }

  // =====================================
  // THÔNG BÁO
  // =====================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // =====================================
  // GIAO DIỆN
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Flashcard',
          style: TextStyle(
            color: Color(0xFF172554),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadWords,
            tooltip: 'Làm mới',
            icon: const Icon(
              Icons.refresh_rounded,
              color: primaryColor,
            ),
          ),
          IconButton(
            onPressed: _shuffleCards,
            tooltip: 'Xáo trộn',
            icon: const Icon(
              Icons.shuffle_rounded,
              color: primaryColor,
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(
            color: primaryColor,
          ),
        )
            : _words.isEmpty
            ? _buildEmptyState()
            : _buildFlashcard(),
      ),
    );
  }

  // =====================================
  // CHƯA CÓ TỪ VỰNG
  // =====================================

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.style_rounded,
              size: 85,
              color: Colors.blue.shade200,
            ),

            const SizedBox(height: 20),

            const Text(
              'Chưa có thẻ học nào',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172554),
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Em hãy vào Từ điển, tra cứu và lưu từ mới. '
                  'Những từ đã lưu sẽ tự động xuất hiện tại đây.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 22),

            ElevatedButton.icon(
              onPressed: _loadWords,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Kiểm tra lại'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================
  // GIAO DIỆN FLASHCARD
  // =====================================

  Widget _buildFlashcard() {
    final word = _currentWord;

    final progress = (_currentIndex + 1) / _words.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TIÊU ĐỀ

          const Text(
            'Cùng ôn tập từ vựng nhé! ✨',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172554),
            ),
          ),

          const SizedBox(height: 7),

          Text(
            'Bộ thẻ của em có ${_words.length} từ đã lưu.',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Đã ghi nhớ: ${_rememberedWords.length} từ',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF16A34A),
            ),
          ),

          const SizedBox(height: 24),

          // TIẾN ĐỘ

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tiến độ học',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),

              Text(
                '${_currentIndex + 1}/${_words.length}',
                style: const TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: const Color(0xFFDBEAFE),
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 25),

          // THẺ GHI NHỚ

          GestureDetector(
            onTap: _flipCard,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: animation,
                    child: child,
                  ),
                );
              },
              child: Container(
                key: ValueKey(
                  '${_currentIndex}_$_showAnswer',
                ),
                width: double.infinity,
                constraints: const BoxConstraints(
                  minHeight: 350,
                ),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _showAnswer
                        ? const [
                      Color(0xFF059669),
                      Color(0xFF047857),
                    ]
                        : const [
                      Color(0xFF2563EB),
                      Color(0xFF1D4ED8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.18),
                      blurRadius: 20,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _showAnswer
                          ? Icons.lightbulb_rounded
                          : Icons.school_rounded,
                      color: Colors.white70,
                      size: 48,
                    ),

                    const SizedBox(height: 22),

                    Text(
                      _showAnswer
                          ? 'NGHĨA TIẾNG VIỆT'
                          : 'TỪ VỰNG TIẾNG ANH',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      _showAnswer
                          ? word.translation
                          : word.word,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),

                    if (!_showAnswer &&
                        word.phonetic.isNotEmpty) ...[
                      const SizedBox(height: 13),

                      Text(
                        word.phonetic,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                    ],

                    if (_showAnswer &&
                        word.translation.isEmpty) ...[
                      const SizedBox(height: 12),

                      const Text(
                        'Chưa có bản dịch cho từ này.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],

                    const SizedBox(height: 30),

                    const Divider(
                      color: Colors.white38,
                    ),

                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.touch_app_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),

                        const SizedBox(width: 7),

                        Text(
                          _showAnswer
                              ? 'Nhấn để xem lại từ tiếng Anh'
                              : 'Nhấn vào thẻ để xem đáp án',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 22),

          // ĐỊNH NGHĨA

          if (_showAnswer && word.definitions.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ĐỊNH NGHĨA',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ...word.definitions.take(3).map(
                        (definition) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '• $definition',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 22),

          // NÚT LẬT THẺ

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _flipCard,
              icon: Icon(
                _showAnswer
                    ? Icons.visibility_rounded
                    : Icons.flip_rounded,
              ),
              label: Text(
                _showAnswer
                    ? 'Xem lại từ tiếng Anh'
                    : 'Hiện đáp án',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ĐÁNH DẤU ĐÃ GHI NHỚ
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _isSavingRemembered ? null : _toggleRemembered,
              icon: _isSavingRemembered
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : Icon(
                _currentWordIsRemembered
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: Text(
                _currentWordIsRemembered
                    ? 'Đã nhớ (nhấn để bỏ đánh dấu)'
                    : 'Đã nhớ',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF16A34A),
                side: const BorderSide(color: Color(0xFF16A34A)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // ĐIỀU HƯỚNG

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                  _currentIndex > 0 ? _previousCard : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Trước'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _nextCard,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Tiếp theo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
