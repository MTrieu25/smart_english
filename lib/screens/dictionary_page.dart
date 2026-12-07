
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

import '../models/vocabulary_word.dart';
import '../services/vocabulary_storage.dart';

class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key});

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  final TextEditingController _controller = TextEditingController();
  final AudioPlayer _audioPlayer = AudioPlayer();

  StreamSubscription<void>? _audioCompleteSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  bool _isLoading = false;
  bool _isPlaying = false;
  bool _isDownloadingAudio = false;
  bool _isSaved = false;

  String? _error;
  String _word = '';
  String _phonetic = '';
  String _translation = '';
  String _audio = '';

  List<String> _definitions = [];
  List<String> _examples = [];

  File? _audioTempFile;

  static const Color primaryColor = Color(0xFF2563EB);

  @override
  void initState() {
    super.initState();

    _audioCompleteSubscription =
        _audioPlayer.onPlayerComplete.listen((event) {
          if (!mounted) return;

          setState(() {
            _isPlaying = false;
          });
        });

    _playerStateSubscription =
        _audioPlayer.onPlayerStateChanged.listen((state) {
          if (!mounted) return;

          setState(() {
            _isPlaying = state == PlayerState.playing;
          });
        });
  }

  // =====================================
  // TRA CỨU TỪ VỰNG
  // =====================================

  Future<void> _searchWord() async {
    final word = _controller.text.trim().toLowerCase();

    if (word.isEmpty) {
      _showMessage('Vui lòng nhập từ tiếng Anh cần tra cứu.');
      return;
    }

    FocusScope.of(context).unfocus();

    try {
      await _audioPlayer.stop();
    } catch (e) {
      debugPrint('Không thể dừng âm thanh cũ: $e');
    }

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _isPlaying = false;
      _isDownloadingAudio = false;
      _isSaved = false;
      _error = null;
      _word = '';
      _phonetic = '';
      _translation = '';
      _audio = '';
      _definitions = [];
      _examples = [];
    });

    try {
      // API 1: TỪ ĐIỂN TIẾNG ANH

      final dictionaryUrl = Uri.https(
        'api.dictionaryapi.dev',
        '/api/v2/entries/en/$word',
      );

      debugPrint('ĐANG TRA CỨU: $dictionaryUrl');

      final response = await http.get(
        dictionaryUrl,
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 20));

      debugPrint('DICTIONARY STATUS: ${response.statusCode}');

      if (response.statusCode == 404) {
        throw Exception('Không tìm thấy từ "$word". Em hãy thử từ khác.');
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Máy chủ từ điển đang gặp sự cố (${response.statusCode}).',
        );
      }

      final data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (data is! List || data.isEmpty) {
        throw Exception('Dữ liệu từ điển không hợp lệ.');
      }

      final entry = Map<String, dynamic>.from(data[0] as Map);

      String phonetic = entry['phonetic']?.toString() ?? '';
      String audio = '';

      final phonetics = entry['phonetics'] as List? ?? [];

      // Lấy phiên âm và đường dẫn âm thanh

      for (final item in phonetics) {
        if (item is! Map) continue;

        final text = item['text']?.toString() ?? '';

        if (phonetic.isEmpty && text.isNotEmpty) {
          phonetic = text;
        }

        final audioValue = item['audio']?.toString().trim() ?? '';

        if (audioValue.isNotEmpty) {
          if (audioValue.startsWith('https://')) {
            audio = audioValue;
            break;
          }

          if (audio.isEmpty) {
            audio = audioValue;
          }
        }
      }

      if (audio.startsWith('//')) {
        audio = 'https:$audio';
      }

      // Lấy định nghĩa và ví dụ

      final definitions = <String>[];
      final examples = <String>[];

      final meanings = entry['meanings'] as List? ?? [];

      for (final meaning in meanings) {
        if (meaning is! Map) continue;

        final partOfSpeech =
            meaning['partOfSpeech']?.toString() ?? '';

        final meaningDefinitions =
            meaning['definitions'] as List? ?? [];

        for (final definition in meaningDefinitions) {
          if (definition is! Map) continue;

          final text = definition['definition']?.toString() ?? '';

          if (text.isNotEmpty) {
            definitions.add('[$partOfSpeech] $text');
          }

          final example = definition['example']?.toString();

          if (example != null && example.isNotEmpty) {
            examples.add(example);
          }
        }
      }

      // API 2: DỊCH SANG TIẾNG VIỆT

      String translation = '';

      try {
        final translationUrl = Uri.https(
          'api.mymemory.translated.net',
          '/get',
          {
            'q': word,
            'langpair': 'en|vi',
          },
        );

        debugPrint('ĐANG DỊCH: $translationUrl');

        final translationResponse = await http.get(
          translationUrl,
          headers: {
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 15));

        debugPrint(
          'TRANSLATION STATUS: ${translationResponse.statusCode}',
        );

        if (translationResponse.statusCode == 200) {
          final translationData = jsonDecode(
            utf8.decode(translationResponse.bodyBytes),
          );

          if (translationData is Map) {
            final responseData = translationData['responseData'];

            if (responseData is Map) {
              translation =
                  responseData['translatedText']?.toString() ?? '';
            }
          }

          translation = translation
              .replaceAll('&quot;', '"')
              .replaceAll('&#39;', "'")
              .replaceAll('&amp;', '&')
              .replaceAll('&lt;', '<')
              .replaceAll('&gt;', '>');
        }

        if (translation.isEmpty) {
          translation =
          'Chưa có bản dịch. Em có thể xem định nghĩa tiếng Anh bên dưới.';
        }
      } on TimeoutException {
        translation =
        'Dịch quá thời gian. Em có thể xem định nghĩa tiếng Anh bên dưới.';
      } catch (e) {
        debugPrint('LỖI DỊCH: $e');

        translation =
        'Chưa thể dịch từ này. Em có thể xem nghĩa tiếng Anh bên dưới.';
      }

      if (!mounted) return;

      setState(() {
        _word = entry['word']?.toString() ?? word;
        _phonetic = phonetic;
        _audio = audio;
        _translation = translation;
        _definitions = definitions;
        _examples = examples;
      });

      // Kiểm tra từ này đã được lưu trước đó hay chưa.
      await _checkSavedWord();

      debugPrint('TRA CỨU THÀNH CÔNG: $_word');
      debugPrint('PHIÊN ÂM: $_phonetic');
      debugPrint('AUDIO URL: $_audio');
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _error = 'Kết nối quá thời gian. Em hãy thử lại nhé.';
      });
    } catch (e) {
      debugPrint('LỖI TRA CỨU: $e');

      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // =====================================
  // KIỂM TRA TỪ ĐÃ LƯU
  // =====================================

  Future<void> _checkSavedWord() async {
    if (_word.isEmpty) return;

    try {
      final saved = await VocabularyStorage.isSaved(_word);

      if (!mounted) return;

      setState(() {
        _isSaved = saved;
      });
    } catch (e) {
      debugPrint('LỖI KIỂM TRA TỪ ĐÃ LƯU: $e');
    }
  }

  // =====================================
  // LƯU TỪ VỰNG / BỎ LƯU
  // =====================================

  Future<void> _toggleSaveWord() async {
    if (_word.isEmpty) return;

    try {
      if (_isSaved) {
        await VocabularyStorage.removeWord(_word);

        if (!mounted) return;

        setState(() {
          _isSaved = false;
        });

        _showMessage('Đã bỏ lưu từ "$_word".');
      } else {
        final vocabulary = VocabularyWord(
          word: _word,
          phonetic: _phonetic,
          translation: _translation,
          definitions: List<String>.from(_definitions),
          examples: List<String>.from(_examples),
          audio: _audio,
        );

        await VocabularyStorage.saveWord(vocabulary);

        if (!mounted) return;

        setState(() {
          _isSaved = true;
        });

        _showMessage('Đã lưu từ "$_word" vào sổ từ vựng!');
      }
    } catch (e) {
      debugPrint('LỖI LƯU TỪ VỰNG: $e');

      _showMessage('Không thể lưu từ vựng. Em hãy thử lại nhé.');
    }
  }

  // =====================================
  // TẢI FILE MP3 VÀ PHÁT ÂM
  // =====================================

  Future<void> _playAudio() async {
    if (_word.isEmpty) {
      _showMessage('Em hãy tra cứu một từ trước nhé.');
      return;
    }

    if (_isDownloadingAudio) return;

    try {
      // Nếu đang phát thì nhấn loa lần nữa để dừng.
      if (_isPlaying) {
        await _audioPlayer.stop();

        if (mounted) {
          setState(() => _isPlaying = false);
        }

        return;
      }

      setState(() => _isDownloadingAudio = true);
      await _audioPlayer.stop();

      debugPrint('========== TẢI FILE PHÁT ÂM ==========');

      // Thử nguồn của từ điển trước nếu đường dẫn hợp lệ.
      final audioCandidates = <MapEntry<String, Uri>>[];

      final dictionaryUri = Uri.tryParse(_audio);

      if (dictionaryUri != null &&
          dictionaryUri.hasScheme &&
          (dictionaryUri.scheme == 'https' ||
              dictionaryUri.scheme == 'http') &&
          dictionaryUri.host.isNotEmpty) {
        audioCandidates.add(
          MapEntry('Free Dictionary API', dictionaryUri),
        );
      }

      // Nguồn dự phòng: Google Translate TTS.
      final fallbackUri = Uri.https(
        'translate.google.com',
        '/translate_tts',
        {
          'ie': 'UTF-8',
          'client': 'tw-ob',
          'tl': 'en-US',
          'q': _word,
        },
      );

      audioCandidates.add(
        MapEntry('Google TTS dự phòng', fallbackUri),
      );

      List<int>? audioBytes;
      String? successfulSource;

      for (final candidate in audioCandidates) {
        try {
          debugPrint('THỬ NGUỒN: ${candidate.key}');
          debugPrint('AUDIO URL: ${candidate.value}');

          final response = await http.get(
            candidate.value,
            headers: {
              'User-Agent': 'Mozilla/5.0',
              'Accept': 'audio/mpeg,audio/*,*/*',
            },
          ).timeout(const Duration(seconds: 20));

          final contentType =
              response.headers['content-type']?.toLowerCase() ?? '';

          debugPrint('AUDIO HTTP STATUS: ${response.statusCode}');
          debugPrint('AUDIO CONTENT TYPE: $contentType');
          debugPrint('AUDIO SIZE: ${response.bodyBytes.length} bytes');

          final bytes = response.bodyBytes;

          // Kiểm tra phản hồi có phải MP3 hay không.
          final isMp3 = bytes.length >= 2 &&
              ((bytes.length >= 3 &&
                  bytes[0] == 0x49 &&
                  bytes[1] == 0x44 &&
                  bytes[2] == 0x33) ||
                  (bytes[0] == 0xFF &&
                      (bytes[1] & 0xE0) == 0xE0));

          final looksLikeAudio =
              contentType.contains('audio/') || isMp3;

          if (response.statusCode == 200 &&
              bytes.isNotEmpty &&
              isMp3 &&
              looksLikeAudio) {
            audioBytes = bytes;
            successfulSource = candidate.key;
            break;
          }

          debugPrint(
            'NGUỒN ${candidate.key} KHÔNG DÙNG ĐƯỢC. '
                'Sẽ thử nguồn tiếp theo.',
          );
        } on TimeoutException {
          debugPrint('NGUỒN ${candidate.key} BỊ TIMEOUT.');
        } catch (e) {
          debugPrint('LỖI NGUỒN ${candidate.key}: $e');
        }
      }

      if (audioBytes == null) {
        throw Exception(
          'Không lấy được âm thanh từ các nguồn hiện có. '
              'Em hãy thử lại sau nhé.',
        );
      }

      // Lưu MP3 vào thư mục tạm rồi phát từ thiết bị.
      final directory = await getTemporaryDirectory();

      if (_audioTempFile != null && await _audioTempFile!.exists()) {
        await _audioTempFile!.delete();
      }

      final file = File(
        '${directory.path}/pronunciation_'
            '${DateTime.now().millisecondsSinceEpoch}.mp3',
      );

      await file.writeAsBytes(audioBytes, flush: true);
      _audioTempFile = file;

      debugPrint('ÂM THANH LẤY TỪ: $successfulSource');
      debugPrint('FILE MP3 ĐÃ LƯU: ${file.path}');

      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(DeviceFileSource(file.path));

      debugPrint('ĐÃ GỬI LỆNH PHÁT FILE MP3');
    } on TimeoutException {
      debugPrint('LỖI: TẢI FILE ÂM THANH QUÁ THỜI GIAN');

      if (mounted) {
        _showMessage('Tải âm thanh quá lâu. Em hãy thử lại nhé.');
      }
    } catch (e, stackTrace) {
      debugPrint('LỖI PHÁT ÂM: $e');
      debugPrint('CHI TIẾT: $stackTrace');

      if (mounted) {
        _showMessage(
          'Chưa thể phát âm thanh. Em hãy thử lại sau nhé.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloadingAudio = false);
      }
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
  // XÓA TỪ ĐANG TRA
  // =====================================

  Future<void> _clearSearch() async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      debugPrint('LỖI DỪNG ÂM THANH: $e');
    }

    if (!mounted) return;

    _controller.clear();

    setState(() {
      _error = null;
      _word = '';
      _phonetic = '';
      _translation = '';
      _audio = '';
      _definitions = [];
      _examples = [];
      _isPlaying = false;
      _isDownloadingAudio = false;
      _isSaved = false;
    });
  }

  // =====================================
  // GIẢI PHÓNG TÀI NGUYÊN
  // =====================================

  @override
  void dispose() {
    _controller.dispose();

    _audioCompleteSubscription?.cancel();
    _playerStateSubscription?.cancel();

    _audioPlayer.dispose();

    final oldFile = _audioTempFile;

    if (oldFile != null) {
      oldFile.delete().catchError((e) {
        debugPrint('Không xóa được file MP3 tạm: $e');
        return oldFile;
      });
    }

    super.dispose();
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
          'Từ điển Anh - Việt',
          style: TextStyle(
            color: Color(0xFF172554),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Khám phá từ vựng mới 📚',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Tra cứu nghĩa, phiên âm và cách sử dụng từ tiếng Anh.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),

              const SizedBox(height: 22),

              // Ô TÌM KIẾM

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: const Color(0xFFDBEAFE),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: primaryColor,
                      size: 25,
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchWord(),
                        decoration: const InputDecoration(
                          hintText: 'Nhập từ tiếng Anh...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    IconButton(
                      onPressed: _isLoading ? null : _clearSearch,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 13),

              // NÚT TRA CỨU

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _searchWord,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    width: 23,
                    height: 23,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Tra cứu từ vựng',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              if (_error != null) _buildError(),

              if (_word.isNotEmpty) ...[
                _buildWordCard(),

                const SizedBox(height: 18),

                _buildSection(
                  title: 'Nghĩa tiếng Việt',
                  icon: Icons.translate_rounded,
                  child: Text(
                    _translation.isEmpty
                        ? 'Chưa có bản dịch.'
                        : _translation,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                _buildSection(
                  title: 'Định nghĩa tiếng Anh',
                  icon: Icons.menu_book_rounded,
                  child: _definitions.isEmpty
                      ? const Text('Chưa có định nghĩa.')
                      : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(
                      _definitions.length,
                          (index) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        child: Text(
                          '${index + 1}. ${_definitions[index]}',
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                if (_examples.isNotEmpty) ...[
                  const SizedBox(height: 15),

                  _buildSection(
                    title: 'Ví dụ sử dụng',
                    icon: Icons.lightbulb_outline_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _examples.take(5).map(
                            (example) => Padding(
                          padding: const EdgeInsets.only(
                            bottom: 10,
                          ),
                          child: Text(
                            '• $example',
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ).toList(),
                    ),
                  ),
                ],
              ] else if (!_isLoading && _error == null) ...[
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 35),
                    child: Column(
                      children: [
                        Icon(
                          Icons.manage_search_rounded,
                          size: 75,
                          color: Colors.blue.shade200,
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Bắt đầu tra cứu từ vựng',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),

                        const SizedBox(height: 6),

                        const Text(
                          'Ví dụ: apple, beautiful, education...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // =====================================
  // THẺ TỪ VỰNG
  // =====================================

  Widget _buildWordCard() {
    return Container(
      width: double.infinity,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TỪ VỰNG ĐÃ TRA CỨU',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            _word,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Text(
                  _phonetic.isEmpty
                      ? 'Chưa có phiên âm'
                      : _phonetic,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // NÚT LƯU TỪ VỰNG

              Material(
                color: Colors.white.withValues(alpha: 0.18),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: _toggleSaveWord,
                  tooltip: _isSaved ? 'Bỏ lưu từ' : 'Lưu từ vựng',
                  icon: Icon(
                    _isSaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _isSaved
                        ? const Color(0xFFFFB4C2)
                        : Colors.white,
                    size: 25,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // NÚT PHÁT ÂM

              Material(
                color: Colors.white.withValues(alpha: 0.18),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: (_word.isEmpty || _isDownloadingAudio)
                      ? null
                      : _playAudio,
                  tooltip: 'Nghe phát âm',
                  icon: _isDownloadingAudio
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : Icon(
                    _isPlaying
                        ? Icons.stop_rounded
                        : Icons.volume_up_rounded,
                    color: _word.isEmpty
                        ? Colors.white38
                        : Colors.white,
                    size: 26,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            _isSaved
                ? 'Đã lưu vào sổ từ vựng ❤️'
                : 'Nhấn trái tim để lưu từ vào sổ từ vựng',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            _isDownloadingAudio
                ? 'Đang tải âm thanh...'
                : _isPlaying
                ? 'Đang phát âm... Nhấn loa để dừng'
                : 'Nhấn biểu tượng loa để nghe phát âm',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // KHUNG NỘI DUNG
  // =====================================

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
              Icon(
                icon,
                color: primaryColor,
                size: 21,
              ),

              const SizedBox(width: 9),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          child,
        ],
      ),
    );
  }

  // =====================================
  // THÔNG BÁO LỖI
  // =====================================

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFFECACA),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.red,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFB91C1C),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
