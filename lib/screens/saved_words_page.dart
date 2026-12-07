
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

import '../models/vocabulary_word.dart';
import '../services/vocabulary_storage.dart';

class SavedWordsPage extends StatefulWidget {
  const SavedWordsPage({super.key});

  @override
  State<SavedWordsPage> createState() => _SavedWordsPageState();
}

class _SavedWordsPageState extends State<SavedWordsPage> {
  List<VocabularyWord> _words = [];

  bool _isLoading = true;

  static const Color primaryColor = Color(0xFF2563EB);

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  // =====================================
  // TẢI DANH SÁCH TỪ VỰNG
  // =====================================

  Future<void> _loadWords() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final words = await VocabularyStorage.getWords();

      if (!mounted) return;

      setState(() {
        _words = words;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('LỖI TẢI SỔ TỪ VỰNG: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Không thể tải danh sách từ vựng.');
    }
  }

  // =====================================
  // XÓA TỪ VỰNG
  // =====================================

  Future<void> _deleteWord(VocabularyWord word) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Xóa từ vựng?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Em có chắc muốn xóa từ "${word.word}" khỏi sổ từ vựng không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await VocabularyStorage.removeWord(word.word);

      if (!mounted) return;

      setState(() {
        _words.removeWhere(
              (item) =>
          item.word.toLowerCase() == word.word.toLowerCase(),
        );
      });

      _showMessage('Đã xóa "${word.word}" khỏi sổ từ vựng.');
    } catch (e) {
      debugPrint('LỖI XÓA TỪ: $e');
      _showMessage('Không thể xóa từ vựng.');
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
  // GIAO DIỆN CHÍNH
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Sổ từ vựng của tôi',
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
        ],
      ),

      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(
            color: primaryColor,
          ),
        )
            : RefreshIndicator(
          onRefresh: _loadWords,
          color: primaryColor,
          child: _words.isEmpty
              ? _buildEmptyState()
              : _buildWordList(),
        ),
      ),
    );
  }

  // =====================================
  // TRẠNG THÁI CHƯA CÓ TỪ
  // =====================================

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),

        Icon(
          Icons.menu_book_rounded,
          size: 85,
          color: Colors.blue.shade200,
        ),

        const SizedBox(height: 18),

        const Center(
          child: Text(
            'Sổ từ vựng còn trống',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172554),
            ),
          ),
        ),

        const SizedBox(height: 8),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 35),
          child: Text(
            'Hãy vào Từ điển, tra cứu từ mới và nhấn biểu tượng trái tim để lưu từ nhé!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }

  // =====================================
  // DANH SÁCH TỪ VỰNG
  // =====================================

  Widget _buildWordList() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(18),
      children: [
        // THẺ THỐNG KÊ

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF2563EB),
                Color(0xFF1D4ED8),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.bookmark_added_rounded,
                color: Colors.white,
                size: 42,
              ),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TỔNG SỐ TỪ ĐÃ LƯU',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '${_words.length} từ vựng',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Danh sách từ đã lưu',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172554),
              ),
            ),

            Text(
              '${_words.length} từ',
              style: const TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        const SizedBox(height: 13),

        ..._words.map(_buildWordCard),
      ],
    );
  }

  // =====================================
  // THẺ TỪ VỰNG
  // =====================================

  Widget _buildWordCard(VocabularyWord word) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  word.word,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172554),
                  ),
                ),
              ),

              IconButton(
                onPressed: () => _deleteWord(word),
                tooltip: 'Xóa từ',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),

          if (word.phonetic.isNotEmpty) ...[
            const SizedBox(height: 3),

            Text(
              word.phonetic,
              style: const TextStyle(
                color: primaryColor,
                fontSize: 14,
              ),
            ),
          ],

          const SizedBox(height: 12),

          const Divider(height: 1),

          const SizedBox(height: 12),

          const Text(
            'NGHĨA TIẾNG VIỆT',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.bold,
              color: Color(0xFF64748B),
            ),
          ),

          const SizedBox(height: 6),

          Text(
            word.translation.isEmpty
                ? 'Chưa có bản dịch'
                : word.translation,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Color(0xFF334155),
            ),
          ),

          if (word.definitions.isNotEmpty) ...[
            const SizedBox(height: 13),

            const Text(
              'ĐỊNH NGHĨA',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1,
                fontWeight: FontWeight.bold,
                color: Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 6),

            ...word.definitions.take(2).map(
                  (definition) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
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

          if (word.examples.isNotEmpty) ...[
            const SizedBox(height: 10),

            const Text(
              'VÍ DỤ',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1,
                fontWeight: FontWeight.bold,
                color: Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 6),

            Text(
              word.examples.first,
              style: const TextStyle(
                fontSize: 13,
                fontStyle: FontStyle.italic,
                height: 1.5,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
