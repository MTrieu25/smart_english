
class VocabularyWord {
  final String word;
  final String phonetic;
  final String translation;
  final List<String> definitions;
  final List<String> examples;
  final String audio;

  const VocabularyWord({
    required this.word,
    required this.phonetic,
    required this.translation,
    required this.definitions,
    required this.examples,
    required this.audio,
  });

  Map<String, dynamic> toJson() {
    return {
      'word': word,
      'phonetic': phonetic,
      'translation': translation,
      'definitions': definitions,
      'examples': examples,
      'audio': audio,
    };
  }

  factory VocabularyWord.fromJson(Map<String, dynamic> json) {
    return VocabularyWord(
      word: json['word']?.toString() ?? '',
      phonetic: json['phonetic']?.toString() ?? '',
      translation: json['translation']?.toString() ?? '',
      definitions: List<String>.from(
        json['definitions'] ?? [],
      ),
      examples: List<String>.from(
        json['examples'] ?? [],
      ),
      audio: json['audio']?.toString() ?? '',
    );
  }
}
