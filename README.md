# Yazım Ustası

Türkçede en sık yanlış yazılan kelimeleri kısa, adım adım ilerleyen derslerle öğreten bir Flutter uygulaması. Öncelik günlük hayattaki yazım; sınava hazırlananlar için de işe yarar.

![Özellik grafiği](store/feature_graphic.png)

## Neler var

- **Öğren:** Bölümlere ayrılmış bir ders yolu. İlk bölüm en sık yapılan dört hata (de/da, ki, mi, kısaltmalar); sonra günlük hayattan başlayıp yabancı kökenli kelimelere, birleşik ve ayrı yazılanlara uzanır. Bir ders %75 doğruyla geçilir ve sıradakini açar.
- **Bugün:** Kaldığın ders, günün kelimesi ve kısa pratikler (günlük tekrar, hata listesi, "Hangisi doğru?", "Doğru mu, yanlış mı?", 60 saniye).
- **Sözlük:** 1000'den fazla kelime, kural sayfaları ve kaydedilenler. Türkçe harf sırasıyla sıralama ve aksan duyarsız arama.
- Her cevaptan sonra anlam ve kısa bir ipucu. Yanlış yapılan kelimeler tekrar listesine girer, doğru bilinince çıkar.
- Açık ve koyu tema. Hesap, reklam ve sunucu yok; ilerleme cihazda saklanır.

Mağaza metinleri: [store/listing.md](store/listing.md)

## Tasarım

Sade bir "düzeltmen" kimliği: kâğıt rengi zemin, mürekkep rengi metin, düzeltmeler için tek bir kırmızı, doğru cevap için yeşil. Öğrenilen kelimeler Literata (serif), arayüz Inter ile yazılır. Renkler `lib/core/theme/palette.dart`, yazı stilleri `lib/core/theme/type.dart` içinde.

## Mimari

Provider ile MVVM. Veriler `assets/data/words.json` ve `assets/data/spelling_rules.json` dosyalarından okunur, ilerleme SharedPreferences ile saklanır.

```
lib/
├── core/            # tema (palette, type, app_theme), Türkçe yardımcıları, config
├── data/
│   ├── datasources/ # JSON ve SharedPreferences erişimi
│   ├── models/      # WordModel, SpellingRuleModel, UserStats, curriculum, practice
│   └── repositories/# kelimeler, kurallar, istatistik, ders yolu, soru üretici
├── viewmodels/      # learn, practice_session, stats, dictionary, time_attack, theme, onboarding
└── views/           # home, learn, practice, dictionary, progress, settings, onboarding, quiz
```

Online kapışma ve liderlik tablosu kodu (`views/online`, `*leaderboard*`, `*online*`) ilk sürümde arayüze bağlı değildir.

## 🔐 Yapılandırma

Backend adresleri derleme anında `--dart-define` ile verilir; APK içine hiçbir ayar dosyası gömülmez. İlk sürüm backend kullanmadığı için varsayılanlar yeterlidir.

```bash
flutter build appbundle --release --dart-define=APP_ENV=production
# İleride backend bağlandığında:
#   --dart-define=API_BASE_URL=https://... --dart-define=SIGNALR_HUB_URL=https://.../gameHub
```

---

## 🚀 Geliştirme & Çalıştırma

### Gereksinimler
- **Flutter SDK:** `3.50+` (Dart `3.14+`)
- **Android Studio / VS Code**

### Komutlar
```bash
# Bağımlılıkları yükleyin
flutter pub get

# Statik kod analizi
flutter analyze

# Birim testleri
flutter test

# Varlıkları paketleme
flutter build bundle

# Uygulamayı cihazda veya emülatörde çalıştırın
flutter run
```

### Google Play Store İçin Yayın Paketi Üretme
İmzalama anahtarı oluşturma ve Play Console adımları için [RELEASE.md](RELEASE.md) dosyasına bakın.

---

## 🔒 Gizlilik

Uygulama kişisel veri toplamaz; tüm ilerleme cihazda saklanır. Tam metin: [PRIVACY_POLICY.md](PRIVACY_POLICY.md)

---

## 👨‍💻 Geliştirici & Lisans

- **Geliştirici:** Inanç Özdil ([@ozdilinanc](https://github.com/ozdilinanc))
- **Android Geliştirici / Organizasyon:** `com.asimptot`
- **Uygulama Paket Adı:** `com.asimptot.yazimi_karistirilan_kelimeler`
- **Lisans:** MIT License
