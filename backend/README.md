# Yarışma sunucusu

Arkadaşla yarış için küçük bir Cloudflare Worker + D1 veritabanı. Hesap yok:
bir oda 6 karakterli koddur, bir oyuncu telefonun bir kez ürettiği rastgele
kimliktir. Sunucuda yalnızca oda kodu, takma ad, doğru sayısı ve süre tutulur.

| İstek | Ne yapar |
| --- | --- |
| `PUT /v1/rooms/:code` | Oda açar. Kod doluysa `created:false` döner. `X-Player` başlığındaki oyuncu oda sahibi olur. |
| `GET /v1/rooms/:code` | Odadakiler (`players`), başlama durumu (`start_in`, milisaniye), rövanş odası (`next`) ve o ana kadarki sonuçlar. `X-Player` başlığı kendi satırını `mine:true`, oda sahibini `host:true` yapar. |
| `POST /v1/rooms/:code/join` | Takma adla bekleme odasına girer. En fazla 8 kişi. |
| `POST /v1/rooms/:code/start` | Yalnız oda sahibi, odada en az 2 kişiyken. Başlangıcı 4 saniye sonrasına sabitler; herkes aynı anda geri sayar. |
| `POST /v1/rooms/:code/rematch` | Üye, rövanş odasının kodunu bildirir. İlk bildirim geçerlidir. |
| `POST /v1/rooms/:code/results` | Sonuç gönderir. Aynı oyuncunun ilk gönderimi geçerlidir, odaya en fazla 8 kişi girer. |

Odalar 14 gün sonra kendiliğinden silinir.

## Yerelde dene (hiçbir şey indirmeden, Node 22+)

```powershell
cd backend
node --test test/*.test.mjs     # sunucu testleri
node dev-server.mjs 8787        # yerel sunucu, bellekte SQLite
```

Uygulamayı ona bağlamak için:

```powershell
flutter run -d chrome --dart-define=DUEL_SERVER=http://localhost:8787
```

## Cloudflare'e yükleme

Ücretsiz plan yeter. Bu adımlar kendi Cloudflare hesabında kaynak oluşturur.

```powershell
cd backend
npx wrangler login
npx wrangler d1 create yazim-yarisma      # çıkan database_id'yi wrangler.jsonc'ye yaz
npx wrangler d1 migrations apply yazim-yarisma --remote
npx wrangler deploy
```

Yükleme bitince çıkan `https://yazim-yarisma.<hesap>.workers.dev` adresini
uygulamaya `--dart-define=DUEL_SERVER=<adres>` ile ver (APK için de aynı).
`DUEL_SERVER` boş verilirse (`--dart-define=DUEL_SERVER=`) uygulama deneme
rakibini kullanır. Canlı adres `lib/core/config/app_config.dart` içinde varsayılan.

Not: Bazı operatörlerde `workers.dev` adreslerine bağlanılamadığı görüldü
(Focus projesinin notlarına bakın). Bağlanılamazsa uygulama "Sunucuya
ulaşılamadı" der ve sonucu kopyalayıp mesajla paylaşmak yine mümkündür.
