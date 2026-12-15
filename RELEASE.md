# Google Play Yayın Rehberi

## 1. İmzalama anahtarı oluştur (bir kez)

Bu anahtarı kaybedersen uygulamayı bir daha güncelleyemezsin. Yedeğini güvenli bir yerde tut; asla git'e ekleme.

```powershell
keytool -genkey -v -keystore $env:USERPROFILE\yazim-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`keytool` PATH'te yoksa Flutter'ın kullandığı JDK'nın içindekini tam yoluyla, başına `&` koyarak çağır. JDK'nın yerini `flutter doctor -v` çıktısındaki "Java binary at" satırı gösterir:

```powershell
& "<JDK klasörü>\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\yazim-upload-key.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Sonra `android/key.properties` dosyasını oluştur (`.gitignore`'da, commit edilmez):

```properties
storePassword=<anahtar deposu şifren>
keyPassword=<anahtar şifren>
keyAlias=upload
storeFile=C:/Users/<kullanıcı>/yazim-upload-key.jks
```

`key.properties` yoksa release derlemesi debug anahtarıyla imzalanır; böyle bir paket Play Console'a yüklenemez.

## 2. Paketi derle

```powershell
flutter build appbundle --release --dart-define=APP_ENV=production
```

Çıktı: `build/app/outputs/bundle/release/app-release.aab`

Her yeni yüklemede `pubspec.yaml` içindeki `version: 1.0.0+1` satırının `+` sonrasındaki sayıyı bir artır.

## 3. Play Console'da doldurulacaklar

| Alan | Ne girilecek |
|---|---|
| Uygulama adı (30 karakter) | Yazımı Karıştırılan Kelimeler |
| Kısa açıklama | README'deki "Kısa Açıklama" |
| Tam açıklama | README'deki "Tam Açıklama" |
| Uygulama ikonu 512x512 | `assets/branding/app_icon.png` dosyasını 512x512'ye küçült |
| Öne çıkan görsel 1024x500 | `store/feature_graphic.png` |
| Telefon ekran görüntüleri | En az 2 adet (9:16). Telefonda/emülatörde çekilecek. |
| Gizlilik politikası URL'si | `PRIVACY_POLICY.md` herkese açık bir adreste yayımlanmalı (ör. GitHub Pages) |
| Kategori | Eğitim |
| İçerik derecelendirmesi | Anketi doldur. Şiddet veya kumar yok. "Kullanıcılar etkileşim kurabilir mi?" sorusuna **Evet** de: Arkadaşla yarışta oyuncular birbirinin takma adını görür. |
| Veri güvenliği | Aşağıdaki "Veri güvenliği formu" bölümüne göre doldur |
| Hedef kitle | 13+ seç. 13 yaş altını seçersen "Aileler" politikası devreye girer ve serbest takma ad özelliği sorun olur. |
| Reklam içeriyor mu | Hayır |
| Uygulama erişimi | "Tüm işlevler özel erişim gerektirmeden kullanılabilir" |

## 4. Veri güvenliği formu

Arkadaşla yarış özelliği sunucuya veri gönderdiği için "Veri toplanmıyor" **seçilmemeli**.

- Uygulama kullanıcı verisi topluyor veya paylaşıyor mu? **Evet**
- Toplanan tüm veriler aktarım sırasında şifreleniyor mu? **Evet** (HTTPS)
- Kullanıcılar verilerinin silinmesini isteyebilir mi? **Evet** (veriler 14 günde kendiliğinden silinir; e-postayla daha önce silinmesi istenebilir)

| Veri türü | Toplanıyor | Paylaşılıyor | İsteğe bağlı mı | Amaç |
|---|---|---|---|---|
| Kişisel bilgiler > Ad (takma ad) | Evet | Hayır | Evet (yalnız yarışta) | Uygulama işlevselliği |
| Uygulama etkinliği > Diğer uygulama içi işlemler (yarış sonucu, cevaplar) | Evet | Hayır | Evet | Uygulama işlevselliği |
| Cihaz veya diğer kimlikler (rastgele oyuncu kimliği) | Evet | Hayır | Evet | Uygulama işlevselliği |

Takma ad ve sonuç aynı odadaki oyunculara gösterilir; Google'ın tanımına göre bu, kullanıcının kendi isteğiyle başkalarına gösterdiği veri olduğundan "paylaşım" sayılmaz. Konum, kişiler, finans, sağlık, fotoğraf, ses, dosya, takvim, web geçmişi, çökme kaydı ve performans verisi toplanmaz.

## 5. Yayından önce

- `PRIVACY_POLICY.md` dosyasını herkese açık bir adreste yayımla. Play Console'daki geliştirici iletişim e-postası da politikadakiyle aynı olsun: ehadinancozdil@gmail.com
- Yarış sunucusunu `workers.dev` yerine kendi alan adına taşı (`backend/README.md`) ve adresi `lib/core/config/app_config.dart` içindeki varsayılana yaz. Uygulama yayımlandıktan sonra adres değişirse eski sürümler sunucuya ulaşamaz.
- Backend'i son haliyle yeniden yükle (`npx wrangler deploy`): takma ad filtresi ve istek sınırı sunucu tarafında çalışır.

## 6. Test kanalı

Yeni geliştirici hesaplarında üretim kanalına çıkmadan önce kapalı testte 12 testçiyle 14 gün test şartı olabilir. Play Console'daki güncel şartı kontrol et.
