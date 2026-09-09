# Yazımı Karıştırılan Kelimeler - Mobil 📱

Türkçede sıkça yazımı karıştırılan ve yanlış bilinen sözcükleri (TDK kurallarına uygun olarak) eğlenceli testler, farklı oyun modları ve zengin bir rehber eşliğinde öğreten modern bir Flutter mobil uygulaması.

---

## 🌟 Temel Özellikler

- **🎯 İkilem Testi (2 Şıklı Mod):** En çok karıştırılan iki varyant arasından doğru olanı seçme, anında TDK püf noktası geri bildirimi.
- **⚡ Doğru mu? Yanlış mı?:** Ekrana gelen kelimenin yazım doğruluğuna hızlı karar verme modu.
- **⏱️ Zamana Karşı (Time Attack):** 60 saniyelik geri sayım, kombo çarpanı ve bonus süre kazanma.
- **⚔️ Online 1v1 Kapışma:** .NET backend / SignalR uyumlu gerçek zamanlı çok oyunculu yarışma modu.
- **🔥 Haftalık Streak Barı:** 7 günlük (Pazartesi - Pazar) görsel ilerleme çubuğu ile düzenli pratik takibi.
- **📖 Yazım Kuralları Rehberi:** *de/da*, *ki*, *mi*, birleşik sözcükler ve TDK kurallarının özet formülleri.
- **🔍 Filtreli Sözlük:** Kategorilere göre listeleme, canlı arama ve kelime detayları.
- **📝 Hata Defteri:** Kullanıcının hata yaptığı kelimeleri biriktirip özel telafi testleri türeten akıllı tekrar alanı.
- **🏆 Profil & Liderlik Tablosu:**
  - **Rozetler (Badges):** Başarımlar ve kilit açma ilerlemesi.
  - **Arkadaşlar (Friends):** Arkadaş listesi ve arkadaş ekleme.
  - **Sıralama (Scores):** Puan ve sıralama listesi.
- **🌙 Karanlık Mod (Dark Mode):** Material 3 uyumlu, göz yormayan açık ve koyu tema desteği.

---

## 🏗️ Mimari Yapı (MVVM)

```
lib/
├── core/
│   ├── constants/             # Renk paleti, stil sabitleri
│   └── theme/                 # Material 3 Açık & Koyu temalar (Google Fonts Outfit)
├── data/
│   ├── datasources/           # Local JSON DataSource & SharedPreferences
│   ├── models/                # WordModel, SpellingRuleModel, UserStats, Profile, Online
│   └── repositories/          # WordRepository, StatsRepository, Rules, Leaderboard, Online
├── viewmodels/                # ChangeNotifier tabanlı MVVM ViewModel sınıfları
└── views/                     # Modern UI Ekranları ve Bileşenleri
    ├── dictionary/            # Kurallar Rehberi & Filtreli Sözlük
    ├── home/                  # Dashboard, Streak Bar, Mod Kartları
    ├── onboarding/            # İlk açılış öğretici ekranı
    ├── online/                # 1v1 kapışma ekranı
    ├── profile/               # Rozetler, Arkadaşlar, Sıralama
    ├── quiz/                  # İkilem, Doğru/Yanlış, Zamana Karşı, Sonuç
    ├── review/                # Hata Defteri
    ├── settings/              # Ayarlar & Tema
    └── widgets/               # Ortak şık bileşenler
```

---

## 🚀 Başlangıç

### Gereksinimler
- **Flutter SDK:** ^3.47.0 (Dart ^3.13.0)

### Kurulum
```bash
# Bağımlılıkları yükleyin
flutter pub get

# Uygulamayı çalıştırın
flutter run

# Testleri çalıştırın
flutter test
```

---

## 👨‍💻 Geliştirici

- **Geliştirici:** Inanç Özdil ([@ozdilinanc](https://github.com/ozdilinanc))
- **Organizasyon / Paket Adı:** `com.asimptot.yazimi_karistirilan_kelimeler`
