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
| İçerik derecelendirmesi | Anketi doldur. Şiddet, kumar veya kullanıcı etkileşimi yok. |
| Veri güvenliği | "Veri toplanmıyor, paylaşılmıyor" |
| Hedef kitle | 13+ önerilir. 13 yaş altını seçersen "Aileler" politikası ek şartlar getirir. |
| Reklam içeriyor mu | Hayır |

## 4. Test kanalı

Yeni geliştirici hesaplarında üretim kanalına çıkmadan önce kapalı testte 12 testçiyle 14 gün test şartı olabilir. Play Console'daki güncel şartı kontrol et.
