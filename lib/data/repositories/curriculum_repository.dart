import '../datasources/preferences_data_source.dart';
import '../models/curriculum.dart';
import '../models/spelling_rule_model.dart';
import '../models/word_model.dart';
import 'spelling_rules_repository.dart';
import 'word_repository.dart';

/// Builds the learning path from the word and rule data.
///
/// The path is deterministic: the same data always produces the same units
/// and lesson ids, so saved progress stays valid between launches.
class CurriculumRepository {
  final WordRepository wordRepository;
  final SpellingRulesRepository rulesRepository;
  final PreferencesDataSource prefs;

  CurriculumRepository({
    required this.wordRepository,
    required this.rulesRepository,
    required this.prefs,
  });

  static const int wordsPerLesson = 8;
  static const int lessonsPerUnit = 5;

  /// Categories in the order a daily-life learner meets them.
  static const List<String> categoryOrder = [
    'Günlük Yaşam',
    'Ayrı Yazılanlar',
    'Birleşik Sözcükler',
    'Yabancı Kökenli',
    'Yiyecek & İçecek',
    'Duygu & Kişilik',
    'Eğitim & Sanat',
    'Sağlık & Bilim',
    'Ekonomi & İş',
    'Teknoloji & Ulaşım',
    'Hukuk & Resmi',
    'Doğa & Çevre',
  ];

  static const Map<String, String> _titles = {
    'Günlük Yaşam': 'Günlük yaşam',
    'Ayrı Yazılanlar': 'Ayrı yazılanlar',
    'Birleşik Sözcükler': 'Birleşik sözcükler',
    'Yabancı Kökenli': 'Yabancı kökenli sözcükler',
    'Yiyecek & İçecek': 'Yiyecek ve içecek',
    'Duygu & Kişilik': 'Duygu ve kişilik',
    'Eğitim & Sanat': 'Eğitim ve sanat',
    'Sağlık & Bilim': 'Sağlık ve bilim',
    'Ekonomi & İş': 'Ekonomi ve iş hayatı',
    'Teknoloji & Ulaşım': 'Teknoloji ve ulaşım',
    'Hukuk & Resmi': 'Resmî yazışma',
    'Doğa & Çevre': 'Doğa ve çevre',
  };

  static const Map<String, String> _descriptions = {
    'Günlük Yaşam': 'Her gün yazdığımız, en sık karıştırılan sözcükler.',
    'Ayrı Yazılanlar': 'Bitişik yazılmaya çok müsait ama ayrı yazılanlar.',
    'Birleşik Sözcükler': 'Anlamı değiştiği için bitişik yazılan sözcükler.',
    'Yabancı Kökenli': 'Başka dillerden gelip yazımı karışanlar.',
    'Yiyecek & İçecek': 'Menüde, markette, mutfakta karşına çıkanlar.',
    'Duygu & Kişilik': 'Duyguları ve insanları anlatan sözcükler.',
    'Eğitim & Sanat': 'Okulda, kitaplarda, sahnede geçenler.',
    'Sağlık & Bilim': 'Doktorda, haberlerde, ders kitaplarında.',
    'Ekonomi & İş': 'E-postalarda ve iş yazışmalarında.',
    'Teknoloji & Ulaşım': 'Ekranda ve yolda karşılaştıkların.',
    'Hukuk & Resmi': 'Dilekçe, sözleşme ve resmî metinler.',
    'Doğa & Çevre': 'Doğayı, hayvanları ve bitkileri anlatanlar.',
  };

  /// Rules that open the first unit of a category.
  static const Map<String, String> _unitOpeningRule = {
    'Ayrı Yazılanlar': 'rule_ikilemeler',
    'Birleşik Sözcükler': 'rule_birlesik_sozcukler',
  };

  /// Rules taught in the very first unit.
  static const List<String> _basicRules = [
    'rule_de_da',
    'rule_ki',
    'rule_mi',
    'rule_bitisik_kaliplar',
    'rule_duzeltme',
  ];

  /// Rule-only units, slotted in after every [_ruleUnitEvery] word units on
  /// the first pass, so rules are spread along the path instead of piled up.
  static const List<({String title, String description, List<String> rules})>
      _ruleUnits = [
    (
      title: 'Büyük harf ve kesme işareti',
      description: 'Adları, tarihleri ve eklerini doğru yazmak.',
      rules: ['rule_buyuk_harf', 'rule_buyuk_harf_tarih', 'rule_kesme'],
    ),
    (
      title: 'Bitişik mi, ayrı mı?',
      description: 'Boşluk bırakıp bırakmamak çoğu hatanın kaynağı.',
      rules: ['rule_birlesik_fiil', 'rule_dis_ic_sira', 'rule_pekistirme'],
    ),
    (
      title: 'Ekler ve bağlaçlar',
      description: 'Sert ünsüzler, “ile” ve sık kullanılan kalıplar.',
      rules: ['rule_sertlesme', 'rule_ile', 'rule_baglac_kaliplari'],
    ),
    (
      title: 'Bitişik mi, ayrı mı? II',
      description: 'Kurumlar, unvanlar, yönler, hayvan ve bitki adları.',
      rules: ['rule_ev_hane_zede', 'rule_bas', 'rule_yonler', 'rule_hayvan_bitki'],
    ),
    (
      title: 'Sayılar ve kısaltmalar',
      description: 'Rakamlara, saatlere ve kısaltmalara gelen ekler.',
      rules: ['rule_sayilar', 'rule_kisaltmalar'],
    ),
  ];
  static const int _ruleUnitEvery = 2;

  List<Unit>? _cache;

  Future<List<Unit>> getUnits() async {
    if (_cache != null) return _cache!;
    final words = await wordRepository.getAllWords();
    final rules = {for (final r in await rulesRepository.getAllRules()) r.id: r};

    final units = <Unit>[];

    // Unit 1: the handful of rules everyone gets wrong in messages.
    final basics = <Lesson>[];
    for (final id in _basicRules) {
      final r = rules[id];
      if (r == null || r.exercises.isEmpty) continue;
      basics.add(_ruleLesson('u1', basics.length, r));
    }
    if (basics.isNotEmpty) {
      units.add(Unit(
        id: 'u1',
        number: 1,
        title: 'Temel kurallar',
        description: 'Mesajlaşırken en sık yapılan hatalar.',
        lessons: basics,
      ));
    }

    // Word units: each category is cut into chunks of 40 words, and the
    // chunks are interleaved so the path keeps changing topic.
    final byCategory = <String, List<List<WordModel>>>{};
    for (final cat in categoryOrder) {
      final list = words.where((w) => w.category == cat).toList()
        ..sort((a, b) => _hash(a.id).compareTo(_hash(b.id)));
      byCategory[cat] = _chunk(list, wordsPerLesson * lessonsPerUnit);
    }

    final rounds = byCategory.values
        .map((c) => c.length)
        .fold<int>(0, (a, b) => a > b ? a : b);
    var wordUnits = 0;
    var nextRuleUnit = 0;
    for (var round = 0; round < rounds; round++) {
      for (final cat in categoryOrder) {
        final chunks = byCategory[cat]!;
        if (round >= chunks.length) continue;
        final unitId = 'u${units.length + 1}';
        final lessons = <Lesson>[];
        if (round == 0 && _unitOpeningRule.containsKey(cat)) {
          final r = rules[_unitOpeningRule[cat]];
          if (r != null && r.exercises.isNotEmpty) {
            lessons.add(_ruleLesson(unitId, 0, r));
          }
        }
        for (final group in _chunk(chunks[round], wordsPerLesson)) {
          lessons.add(Lesson(
            id: '$unitId.${lessons.length}',
            unitId: unitId,
            indexInUnit: lessons.length,
            kind: LessonKind.words,
            title: _lessonTitle(group),
            words: group,
          ));
        }
        final part = chunks.length > 1 ? ' ${_roman(round + 1)}' : '';
        units.add(Unit(
          id: unitId,
          number: units.length + 1,
          title: '${_titles[cat] ?? cat}$part',
          description: _descriptions[cat] ?? '',
          lessons: lessons,
        ));
        wordUnits++;
        if (wordUnits % _ruleUnitEvery == 0 && nextRuleUnit < _ruleUnits.length) {
          _addRuleUnit(units, _ruleUnits[nextRuleUnit++], rules);
        }
      }
    }
    // Data too small to reach every slot: append what is left.
    while (nextRuleUnit < _ruleUnits.length) {
      _addRuleUnit(units, _ruleUnits[nextRuleUnit++], rules);
    }

    _cache = units;
    return units;
  }

  Future<List<Lesson>> getAllLessons() async =>
      (await getUnits()).expand((u) => u.lessons).toList();

  Future<PathProgress> getProgress() => prefs.loadPathProgress();

  Future<PathProgress> markLessonDone(String lessonId, double accuracy) async {
    final current = await prefs.loadPathProgress();
    final map = Map<String, double>.from(current.completed);
    final previous = map[lessonId] ?? 0;
    map[lessonId] = accuracy > previous ? accuracy : previous;
    final updated = PathProgress(completed: map);
    await prefs.savePathProgress(updated);
    return updated;
  }

  void _addRuleUnit(
    List<Unit> units,
    ({String title, String description, List<String> rules}) spec,
    Map<String, SpellingRuleModel> rules,
  ) {
    final unitId = 'u${units.length + 1}';
    final lessons = <Lesson>[];
    for (final id in spec.rules) {
      final r = rules[id];
      if (r == null || r.exercises.isEmpty) continue;
      lessons.add(_ruleLesson(unitId, lessons.length, r));
    }
    if (lessons.isEmpty) return;
    units.add(Unit(
      id: unitId,
      number: units.length + 1,
      title: spec.title,
      description: spec.description,
      lessons: lessons,
    ));
  }

  Lesson _ruleLesson(String unitId, int index, SpellingRuleModel r) => Lesson(
        id: '$unitId.$index',
        unitId: unitId,
        indexInUnit: index,
        kind: LessonKind.rule,
        title: r.shortTitle,
        rule: r,
      );

  /// "yalnız, herkes, orijinal…" — the first three words of the lesson.
  static String _lessonTitle(List<WordModel> words) {
    final names = words.take(3).map((w) => w.correct.toLowerCase()).join(', ');
    return '$names…';
  }

  /// Splits into chunks of [size]; a tiny tail is merged into the last chunk.
  static List<List<T>> _chunk<T>(List<T> list, int size) {
    final out = <List<T>>[];
    for (var i = 0; i < list.length; i += size) {
      out.add(list.sublist(i, i + size > list.length ? list.length : i + size));
    }
    if (out.length > 1 && out.last.length < size / 2) {
      final tail = out.removeLast();
      out.last = [...out.last, ...tail];
    }
    return out;
  }

  /// FNV-1a, so the word order does not depend on Random's implementation.
  static int _hash(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  static String _roman(int n) =>
      const ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X']
          [n.clamp(0, 10)];
}
