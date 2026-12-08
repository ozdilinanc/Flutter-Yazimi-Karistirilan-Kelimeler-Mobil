class WordModel {
  final String id;
  final String correct;
  final List<String> wrongVariants;
  final String category;
  final String meaning;
  final String exampleSentence;
  final String tip;

  const WordModel({
    required this.id,
    required this.correct,
    required this.wrongVariants,
    required this.category,
    required this.meaning,
    required this.exampleSentence,
    required this.tip,
  });

  factory WordModel.fromJson(Map<String, dynamic> json) {
    return WordModel(
      id: json['id'] as String,
      correct: json['correct'] as String,
      wrongVariants:
          (json['wrong_variants'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      category: json['category'] as String? ?? 'Genel',
      meaning: json['meaning'] as String? ?? '',
      exampleSentence: json['example_sentence'] as String? ?? '',
      tip: json['tip'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'correct': correct,
      'wrong_variants': wrongVariants,
      'category': category,
      'meaning': meaning,
      'example_sentence': exampleSentence,
      'tip': tip,
    };
  }

  String get primaryWrong =>
      wrongVariants.isNotEmpty ? wrongVariants.first : '$correct (yanlış)';

  /// Label shown while a question is open. Spacing categories would give the
  /// answer away, so they get a neutral label instead.
  String get quizLabel =>
      category == 'Ayrı Yazılanlar' || category == 'Birleşik Sözcükler'
      ? 'Ayrı mı, bitişik mi?'
      : category;
}
