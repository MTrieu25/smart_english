import 'package:shared_preferences/shared_preferences.dart';

class ProgressStorage {
  static const String _quizScoresKey = 'quiz_scores';
  static const String _rememberedWordsKey = 'remembered_words';

  // Lưu điểm phần trăm của một bài kiểm tra đã hoàn thành.
  static Future<void> saveQuizResult({
    required int score,
    required int total,
  }) async {
    if (total <= 0) return;

    final prefs = await SharedPreferences.getInstance();
    final scores = prefs.getStringList(_quizScoresKey) ?? [];

    final percentage = (score / total * 100).round();
    scores.add(percentage.toString());

    await prefs.setStringList(_quizScoresKey, scores);
  }

  // Lấy toàn bộ điểm các bài kiểm tra.
  static Future<List<int>> getQuizScores() async {
    final prefs = await SharedPreferences.getInstance();
    final scores = prefs.getStringList(_quizScoresKey) ?? [];

    return scores
        .map((value) => int.tryParse(value))
        .whereType<int>()
        .toList();
  }

  // Tổng số bài kiểm tra đã hoàn thành.
  static Future<int> getQuizCount() async {
    final scores = await getQuizScores();
    return scores.length;
  }

  // Điểm phần trăm cao nhất.
  static Future<int> getBestScore() async {
    final scores = await getQuizScores();

    if (scores.isEmpty) return 0;

    return scores.reduce((a, b) => a > b ? a : b);
  }

  // Điểm phần trăm của bài gần nhất.
  static Future<int> getLatestScore() async {
    final scores = await getQuizScores();

    if (scores.isEmpty) return 0;

    return scores.last;
  }

  // Lấy danh sách từ đã được đánh dấu là ghi nhớ.
  static Future<List<String>> getRememberedWords() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_rememberedWordsKey) ?? [];
  }

  // Kiểm tra một từ đã được ghi nhớ hay chưa.
  static Future<bool> isWordRemembered(String word) async {
    final words = await getRememberedWords();
    final normalized = word.trim().toLowerCase();
    return words.any((item) => item.trim().toLowerCase() == normalized);
  }

  // Trả về true nếu đây là từ mới được ghi nhận.
  static Future<bool> markWordRemembered(String word) async {
    final normalized = word.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    final prefs = await SharedPreferences.getInstance();
    final words = prefs.getStringList(_rememberedWordsKey) ?? [];
    final alreadyRemembered = words.any(
          (item) => item.trim().toLowerCase() == normalized,
    );

    if (alreadyRemembered) return false;

    words.add(normalized);
    await prefs.setStringList(_rememberedWordsKey, words);
    return true;
  }

  // Bỏ đánh dấu một từ đã ghi nhớ.
  static Future<void> unmarkWordRemembered(String word) async {
    final normalized = word.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final words = prefs.getStringList(_rememberedWordsKey) ?? [];

    words.removeWhere(
          (item) => item.trim().toLowerCase() == normalized,
    );

    await prefs.setStringList(_rememberedWordsKey, words);
  }

  // Tổng số từ khác nhau đã ghi nhớ.
  static Future<int> getRememberedWordCount() async {
    final words = await getRememberedWords();
    return words.length;
  }
}
