import 'package:flutter_test/flutter_test.dart';
import 'package:yazimi_karistirilan_kelimeler/core/utils/name_filter.dart';

// Same cases as backend/test/rooms.test.mjs, so the two lists stay in step.
void main() {
  test('swear words are refused', () {
    for (final bad in ['amk', 'Orospu çocuğu', 'S1KT1R', 'ya rrak', 'mal oğlu', 'PİÇ']) {
      expect(NameFilter.isOffensive(bad), isTrue, reason: bad);
    }
  });

  test('ordinary names pass, including ones that fold close to a root', () {
    for (final ok in ['Işık', 'Deniz', 'Gökay', 'Maltepeli', 'Pıçak', 'Sıkı Kerem', 'Ayşe 2']) {
      expect(NameFilter.isOffensive(ok), isFalse, reason: ok);
    }
  });
}
