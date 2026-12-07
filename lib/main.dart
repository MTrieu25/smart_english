
import 'package:flutter/material.dart';

import 'screens/quiz_page.dart';
import 'screens/dictionary_page.dart';
import 'screens/saved_words_page.dart';
import 'screens/flashcard_page.dart' as flashcard;

import 'services/vocabulary_storage.dart';
import 'services/progress_storage.dart' as progress;

void main() {
  runApp(const SmartEnglishApp());
}

// ==========================================
// ỨNG DỤNG SMART ENGLISH
// ==========================================

class SmartEnglishApp extends StatelessWidget {
  const SmartEnglishApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart English',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F8FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      home: const MainScreen(),
    );
  }
}

// ==========================================
// MÀN HÌNH CHÍNH
// ==========================================

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;

  int savedWordCount = 0;
  int rememberedWordCount = 0;
  int quizCount = 0;
  int bestQuizScore = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedWordCount();
  }

  // Lấy dữ liệu tiến độ học tập
  Future<void> _loadSavedWordCount() async {
    try {
      final count = await VocabularyStorage.getWordCount();
      final rememberedCount =
      await progress.ProgressStorage.getRememberedWordCount();
      final totalQuizzes =
      await progress.ProgressStorage.getQuizCount();
      final bestScore =
      await progress.ProgressStorage.getBestScore();

      if (!mounted) return;

      setState(() {
        savedWordCount = count;
        rememberedWordCount = rememberedCount;
        quizCount = totalQuizzes;
        bestQuizScore = bestScore;
      });
    } catch (e) {
      debugPrint('LỖI TẢI TIẾN ĐỘ HỌC TẬP: $e');
    }
  }

  // Chuyển màn hình
  void _navigateTo(int index) {
    setState(() {
      selectedIndex = index;
    });

    if (index == 0 || index == 4) {
      _loadSavedWordCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomePage(
        savedWordCount: savedWordCount,
        rememberedWordCount: rememberedWordCount,
        quizCount: quizCount,
        bestQuizScore: bestQuizScore,
        onNavigate: _navigateTo,
      ),
      const DictionaryPage(),
      const flashcard.FlashcardPage(),
      const QuizPage(),
      const SavedWordsPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _navigateTo,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDBEAFE),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            label: 'Từ điển',
          ),
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            selectedIcon: Icon(Icons.style_rounded),
            label: 'Flashcard',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz_rounded),
            label: 'Kiểm tra',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks_rounded),
            label: 'Sổ từ',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// TRANG CHỦ
// ==========================================

class HomePage extends StatelessWidget {
  final int savedWordCount;
  final int rememberedWordCount;
  final int quizCount;
  final int bestQuizScore;
  final Function(int) onNavigate;

  const HomePage({
    super.key,
    required this.savedWordCount,
    required this.rememberedWordCount,
    required this.quizCount,
    required this.bestQuizScore,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SMART ENGLISH',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E40AF),
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      'Learn English Every Day',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Chức năng thông báo sẽ được phát triển sau.',
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  size: 27,
                ),
              ),
            ],
          ),

          const SizedBox(height: 26),

          // WELCOME
          const Text(
            'Xin chào! 👋',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172554),
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Hôm nay bạn muốn học từ vựng gì?',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF64748B),
            ),
          ),

          const SizedBox(height: 22),

          // BANNER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF2563EB),
                  Color(0xFF1D4ED8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mỗi ngày một chút!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Chinh phục tiếng Anh\nbằng cách học mỗi ngày.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 17),
                      FilledButton(
                        onPressed: () => onNavigate(1),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF2563EB),
                        ),
                        child: const Text('Bắt đầu học'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: 85,
                ),
              ],
            ),
          ),

          const SizedBox(height: 26),

          // STATISTICS
          const Text(
            'Tổng quan học tập',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172554),
            ),
          ),

          const SizedBox(height: 14),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _statCard(
                icon: Icons.bookmark_rounded,
                title: 'Từ đã lưu',
                value: savedWordCount.toString(),
                color: const Color(0xFF2563EB),
                background: const Color(0xFFEFF6FF),
              ),
              _statCard(
                icon: Icons.check_circle_rounded,
                title: 'Đã ghi nhớ',
                value: rememberedWordCount.toString(),
                color: const Color(0xFF16A34A),
                background: const Color(0xFFECFDF5),
              ),
              _statCard(
                icon: Icons.emoji_events_rounded,
                title: 'Điểm cao nhất',
                value: '$bestQuizScore%',
                color: const Color(0xFFCA8A04),
                background: const Color(0xFFFEFCE8),
              ),
              _statCard(
                icon: Icons.quiz_rounded,
                title: 'Bài kiểm tra',
                value: quizCount.toString(),
                color: const Color(0xFF9333EA),
                background: const Color(0xFFFAF5FF),
              ),
            ],
          ),

          const SizedBox(height: 27),

          // FEATURES
          const Text(
            'Khám phá chức năng',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172554),
            ),
          ),

          const SizedBox(height: 14),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _featureCard(
                icon: Icons.menu_book_rounded,
                title: 'Tra từ điển',
                subtitle: 'Tra cứu Anh - Việt',
                color: const Color(0xFF2563EB),
                background: const Color(0xFFEFF6FF),
                onTap: () => onNavigate(1),
              ),
              _featureCard(
                icon: Icons.style_rounded,
                title: 'Flashcard',
                subtitle: 'Học từ qua thẻ nhớ',
                color: const Color(0xFF16A34A),
                background: const Color(0xFFECFDF5),
                onTap: () => onNavigate(2),
              ),
              _featureCard(
                icon: Icons.quiz_rounded,
                title: 'Kiểm tra',
                subtitle: 'Thử thách kiến thức',
                color: const Color(0xFF9333EA),
                background: const Color(0xFFFAF5FF),
                onTap: () => onNavigate(3),
              ),
              _featureCard(
                icon: Icons.bookmarks_rounded,
                title: 'Sổ từ vựng',
                subtitle: '$savedWordCount từ đã lưu',
                color: const Color(0xFFEA580C),
                background: const Color(0xFFFFF7ED),
                onTap: () => onNavigate(4),
              ),
            ],
          ),

          const SizedBox(height: 27),

          // DAILY TIP
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lightbulb_rounded,
                  color: Color(0xFFF59E0B),
                  size: 32,
                ),
                SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mẹo học tiếng Anh',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Hãy học 5 - 10 từ mới mỗi ngày '
                            'để cải thiện vốn từ vựng nhé!',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          height: 1.5,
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
    );
  }

  // =====================================
  // CARD THỐNG KÊ
  // =====================================

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // CARD CHỨC NĂNG
  // =====================================

  Widget _featureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color background,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// CÁC MÀN HÌNH CHỨC NĂNG TẠM THỜI
// ==========================================

class FeaturePage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const FeaturePage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 75,
              color: const Color(0xFF2563EB),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172554),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Tính năng đang được phát triển.',
              style: TextStyle(
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
