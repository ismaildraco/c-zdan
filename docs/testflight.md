# TestFlight'a yükleme

Derleme GitHub Actions'ta, bir macOS makinesinde yapılır
([`.github/workflows/ios-testflight.yml`](../.github/workflows/ios-testflight.yml)).
Mac gerekmez. Aşağıdaki hesap adımlarını bir kez yaparsın.

Gerekli: ücretli Apple Developer Program üyeliği.

## 1. Supabase

1. [supabase.com](https://supabase.com) üzerinde yeni bir proje aç.
2. SQL Editor'de şu iki dosyanın içeriğini **bu sırayla** çalıştır:
   `supabase/migrations/20261124000000_init.sql`, sonra
   `supabase/migrations/20261128000000_add_gold22_silver.sql`.
3. Authentication → URL Configuration → Redirect URLs listesine ekle:
   `io.cuzdan.app://login-callback/`
4. Project Settings → API Keys sayfasından **Project URL** ve **Publishable key**
   (`sb_publishable_...`) değerlerini al.

**Secret / `service_role` anahtarını hiçbir yere koyma.**

Ayrıntılar: [`supabase/README.md`](../supabase/README.md).

## 2. Apple

1. [developer.apple.com](https://developer.apple.com/account/resources/identifiers/list) →
   Identifiers → **+** → App IDs → App. Bundle ID (Explicit): `com.cuzdan.cuzdan`.
   Ek yetenek (capability) seçme. "Not available" derse başka bir kimlik gerekir;
   projede de değiştirilmesi gerekir.
2. [App Store Connect](https://appstoreconnect.apple.com) → Apps → **+** → New App:
   platform iOS, dil Türkçe, Bundle ID olarak yukarıdaki, SKU `cuzdan`. Ad App
   Store'da benzersiz olmalı; yalın "Yastık Altım" adlı bir uygulama zaten var,
   ek sözcüklü bir ad yaz (telefondaki ad yine "Yastık Altım" kalır).
3. App Store Connect → Users and Access → Integrations → App Store Connect API →
   Team Keys → **+**. Rol: **Admin** (bulut imzalama bunu ister). `.p8` dosyasını
   indir (yalnızca bir kez indirilebilir). **Key ID** ve sayfanın üstündeki
   **Issuer ID** değerlerini not et.
4. [Üyelik sayfasından](https://developer.apple.com/account) **Team ID** değerini al.

## 3. GitHub

Depo → Settings → Secrets and variables → Actions.

**Secrets** sekmesi:

| Ad | Değer |
|---|---|
| `APPLE_TEAM_ID` | Team ID |
| `ASC_KEY_ID` | Key ID |
| `ASC_ISSUER_ID` | Issuer ID |
| `ASC_PRIVATE_KEY` | `.p8` dosyasının tüm içeriği (BEGIN ve END satırlarıyla) |

**Variables** sekmesi:

| Ad | Değer |
|---|---|
| `SUPABASE_URL` | Project URL |
| `SUPABASE_ANON_KEY` | Publishable key |

`.p8` dosyasını depoya ya da sohbete koyma. Bu anahtar App Store Connect hesabında
Admin yetkisi verir; sızdığından şüphelenirsen aynı sayfadan iptal et (Revoke).

## 4. Yükle

Depo → Actions → **iOS TestFlight** → Run workflow. Seçenekler varsayılanda
kalabilir (yükle: açık, fiyat: `harem`, reklam: `test`). Reklamı `live` yapmayı
yalnızca App Store'a gönderilecek derlemede düşün (bkz. ana README, Reklamlar).

Başarılı olursa derleme birkaç dakika ile yarım saat içinde App Store Connect →
uygulama → TestFlight altında görünür.

1. "Missing Compliance" yazıyorsa şifreleme sorusunu yanıtla. Uygulama yalnızca
   standart HTTPS/TLS kullanır.
2. Internal Testing altında bir grup oluştur, kendini ekle.
3. iPhone'a TestFlight uygulamasını kur ve davetle uygulamayı yükle.

Her çalıştırma yeni bir derleme numarası alır (GitHub'ın çalıştırma numarası).

## Sınırlar

- Uygulama simgesi [`tool/ikon_uret.ps1`](../tool/ikon_uret.ps1) ile çizilir.
  Simgeyi değiştirirsen betiği Windows'ta yeniden çalıştırıp PNG'leri gönder.
- `harem` fiyatları kişisel deneme içindir. Başkalarına dağıtmadan önce Harem
  Altın'dan izin al (bkz. [ana README](../README.md)).
