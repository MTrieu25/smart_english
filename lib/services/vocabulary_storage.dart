
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/vocabulary_word.dart';

class VocabularyStorage {
  static const String _storageKey = 'saved_vocabulary';

  // Lấy toàn bộ từ vựng đã lưu.
  static Future<List<VocabularyWord>> getWords() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getStringList(_storageKey) ?? [];

    final words = <VocabularyWord>[];

    for (final item in savedData) {
      try {
        final json = jsonDecode(item);

        if (json is Map<String, dynamic>) {
          words.add(VocabularyWord.fromJson(json));
        }
      } catch (e) {
        // Bỏ qua dữ liệu lỗi để không làm hỏng danh sách.
      }
    }

    return words;
  }

  // Lưu một từ mới.
  // Nếu từ đã tồn tại thì cập nhật thông tin của từ đó.
  static Future<void> saveWord(VocabularyWord word) async {
    final prefs = await SharedPreferences.getInstance();

    final words = await getWords();

    words.removeWhere(
          (item) => item.word.toLowerCase() == word.word.toLowerCase(),
    );

    words.insert(0, word);

    final savedData = words
        .map((item) => jsonEncode(item.toJson()))
        .toList();

    await prefs.setStringList(_storageKey, savedData);
  }

  // Kiểm tra từ đã được lưu chưa.
  static Future<bool> isSaved(String word) async {
    final words = await getWords();

    return words.any(
          (item) => item.word.toLowerCase() == word.toLowerCase(),
    );
  }

  // Xóa một từ khỏi sổ từ vựng.
  static Future<void> removeWord(String word) async {
    final prefs = await SharedPreferences.getInstance();

    final words = await getWords();

    words.removeWhere(
          (item) => item.word.toLowerCase() == word.toLowerCase(),
    );

    final savedData = words
        .map((item) => jsonEncode(item.toJson()))
        .toList();

    await prefs.setStringList(_storageKey, savedData);
  }

  // Đếm số từ đã lưu.
  static Future<int> getWordCount() async {
    final words = await getWords();
    return words.length;
  }
}
