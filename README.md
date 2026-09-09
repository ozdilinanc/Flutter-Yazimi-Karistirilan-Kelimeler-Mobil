# 📚 Yazımı Karıştırılan Kelimeler - Mobil

[![Flutter Version](https://img.shields.io/badge/Flutter-3.47.2-02569B?logo=flutter)](https://flutter.dev)
[![Dart Version](https://img.shields.io/badge/Dart-3.13.2-0175C2?logo=dart)](https://dart.dev)
[![Architecture](https://img.shields.io/badge/Architecture-MVVM-4CAF50)](#-mimari-yapı-mvvm)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-orange)](#)

Türkçede sıkça yazımı karıştırılan ve yanlış bilinen sözcükleri (TDK kurallarına uygun olarak) eğlenceli testler, farklı oyun modları, çevrim içi kapışma ve kapsamlı bir yazım kılavuzu eşliğinde öğreten modern bir Flutter mobil uygulaması.

---

## 📱 Google Play Store Tanıtım & ASO Paketi

> Uygulamayı Google Play Console'a yüklerken doğrudan kopyalayıp kullanabileceğiniz mağaza metinleri ve ASO anahtar kelimeleri:

### 🏷️ Kısa Açıklama (Short Description - Maks. 80 Karakter)
```text
Yazımı karıştırılan kelimeleri eğlenceli testlerle ve TDK kurallarıyla öğrenin!
```

### 📝 Tam Açıklama (Full Description - Google Play Formatında)
```text
Türkçede en çok karıştırılan kelimeleri öğrenmek artık hem çok kolay hem de çok eğlenceli!

"Yalnız" mı yoksa "Yanlız" mı? "Orijinal" mi "Orjinal" mi? "Herkes" mi "Herkez" mi?
YKS, KPSS, LGS, DGS, ALES sınavlarına hazırlanıyor ya da günlük yazışmalarınızda kusursuz bir Türkçe kullanmak istiyorsanız, "Yazımı Karıştırılan Kelimeler" tam size göre!

🌟 ÖNE ÇIKAN ÖZELLİKLER:

🎯 1. İKİLEM TESTİ (Klasik Mod)
En çok karıştırılan iki şık arasından doğru olanı seçin! Her sorunun ardından kelimenin kökeni, anlamı ve akılda kalıcı TDK püf noktası anında ekranda.

⚡ 2. DOĞRU MU? YANLIŞ MI? (Hızlı Karar Modu)
Ekranda beliren sözcüğün yazımına saniyeler içinde karar verin, reflekslerinizi ve kelime hafızanızı geliştirin.

⏱️ 3. ZAMANA KARŞI (Time Attack)
60 saniyede kaç kelimeyi doğru bilebilirsiniz? Arka arkaya doğru bildikçe kombo çarpanınız ve puanınız katlansın!

⚔️ 4. ÇEVRİM İÇİ 1v1 KAPIŞMA (Online Çok Oyunculu)
Rastgele bir dilseverle veya arkadaşlarınızla canlı olarak eşleşin; aynı soruları aynı anda çözüp kimin daha bilgili olduğunu gösterin!

🔥 5. GÖRSEL GÜNLÜK STREAK (Haftalık Seri Barı)
Her gün düzenli pratik yapın, 7 günlük serinizi koruyun ve haftalık başarı alevini yakın!

📖 6. TDK YAZIM KURALLARI REHBERİ
Sadece kelimeleri ezberlemeyin, mantığını kavrayın:
• "de / da" bağlacı ve ekinin yazımı
• "ki" bağlacı (SOMBAHÇEMİ formülü)
• "mi / mı" soru eki kuralları
• Birleşik sözcükler, ikilemeler ve kısaltmaların yazımı

🔍 7. FİLTRELİ SÖZLÜK
Yüzlerce kelime arasında kategoriye göre filtreleme yapın, arama çubuğu ile anında aradığınız kelimenin doğru yazılışına ve örnek cümlelerine ulaşın.

📝 8. AKILLI HATA DEFTERİ
Test çözerken yanlış bildiğiniz kelimeler otomatik olarak hata defterinize kaydedilir. Tek tıkla sadece yanlış yaptığınız kelimelerden telafi testleri çözebilirsiniz.

🏆 9. ROZETLER & LİDERLİK TABLOSU
Başarımların kilidini açın, arkadaşlarınız arasında ve genel sıralamada zirveye tırmanın!

🌙 10. KARANLIK MOD & ÇEVRİM DIŞI KULLANIM
İster açık ister koyu tema. İnternetiniz olmasa bile tüm tekil modlar ve sözlük kesintisiz yanınızda!

Türkçenizi zenginleştirmek ve yazım hatalarına kalıcı olarak veda etmek için hemen ücretsiz indirin!
```

### 🔑 ASO Anahtar Kelimeleri (Keywords)
```text
yazımı karıştırılan kelimeler, tdk sözlük, yazım kuralları, imla kılavuzu, kpss türkçe, yks türkçe, kelime oyunu, türkçe test, türkçe kelime bilgisi, dil bilgisi, de da yazımı, ki yazımı
```

---

## 🏗️ Mimari Yapı (Clean Architecture & MVVM)

Proje, hem çevrim dışı (offline-first) çalışacak hem de **.NET (ASP.NET Core Web API & SignalR)** backend ile gerçek zamanlı çok oyunculu kapışmaya bağlanabilecek şekilde modüler olarak geliştirilmiştir:

```
lib/
├── core/
│   ├── constants/             # Renk paleti, stil sabitleri (AppColors)
│   └── theme/                 # Material 3 Açık & Koyu temalar (Google Fonts Outfit)
├── data/
│   ├── datasources/           # Local JSON DataSource & SharedPreferences
│   ├── models/                # WordModel, SpellingRuleModel, UserStats, Profile, Online
│   └── repositories/          # WordRepository, StatsRepository, Rules, Leaderboard, Online
├── viewmodels/                # ChangeNotifier tabanlı MVVM ViewModel sınıfları
│   ├── classic_quiz_viewmodel.dart
│   ├── true_false_quiz_viewmodel.dart
│   ├── time_attack_viewmodel.dart
│   ├── dictionary_viewmodel.dart
│   ├── spelling_rules_viewmodel.dart
│   ├── leaderboard_viewmodel.dart
│   ├── online_battle_viewmodel.dart
│   ├── stats_viewmodel.dart
│   ├── theme_viewmodel.dart
│   └── onboarding_viewmodel.dart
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

## 🔐 Ortam Değişkenleri (.env) & Backend Yapılandırması

Uygulama, backend bağlantı bilgilerini ve gizli anahtarları asla kod içine hardcoded (sabit) gömmez. Tüm ayarlar `flutter_dotenv` ve `AppConfig` üzerinden yönetilir.

1. Proje kök dizinindeki `.env.example` dosyasını kopyalayarak `.env` oluşturun:
```bash
cp .env.example .env
```
2. `.env` dosyası içindeki .NET Web API ve SignalR Hub adreslerini kendi yerel veya sunucu ortamınıza göre düzenleyin:
```env
# .NET Web API & SignalR Configuration
API_BASE_URL=https://api.yazim.asimptot.com
SIGNALR_HUB_URL=https://api.yazim.asimptot.com/gameHub
APP_ENV=development
API_TIMEOUT_MS=15000
```
> [!NOTE]
> `.env` dosyası `.gitignore`'da tanımlıdır ve git geçmişine asla dahil edilmez. GitHub'da yalnızca şablon olan `.env.example` takip edilir.

---

## 🚀 Geliştirme & Çalıştırma

### Gereksinimler
- **Flutter SDK:** `^3.47.0` (Dart `^3.13.0`)
- **Android Studio / VS Code**

### Komutlar
```bash
# Bağımlılıkları yükleyin
flutter pub get

# Statik kod analizi (0 hata / 0 uyarı)
flutter analyze

# Birim testleri
flutter test

# Varlıkları paketleme
flutter build bundle

# Uygulamayı cihazda veya emülatörde çalıştırın
flutter run
```

### Google Play Store İçin Yayın Paketi Üretme
```bash
# Android App Bundle (.aab) üretimi
flutter build appbundle --release
```

---

## 🔒 Gizlilik Politikası Özeti (Privacy Policy Placeholder)

Bu uygulama kullanıcıların kişisel gizliliğine tam saygı duyar:
- Tekil oyun modlarında çözülen testler, skorlar ve hata defteri **tamamen yerel cihazda (SharedPreferences)** saklanır.
- Kullanıcıdan gereksiz izinler (konum, mikrofon, rehber vb.) talep edilmez.
- Çevrim içi çok oyunculu modda yalnızca seçilen takma ad (kullanıcı adı) ve oyun skorları kullanılır.

---

## 👨‍💻 Geliştirici & Lisans

- **Geliştirici:** Inanç Özdil ([@ozdilinanc](https://github.com/ozdilinanc))
- **Android Geliştirici / Organizasyon:** `com.asimptot`
- **Uygulama Paket Adı:** `com.asimptot.yazimi_karistirilan_kelimeler`
- **Lisans:** MIT License
