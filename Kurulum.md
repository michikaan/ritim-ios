# Ritim'i Mac olmadan iPhone'a kurma

Bu proje iOS 17.4 ve üzeri içindir. Derleme Codemagic'in bulut Mac'lerinde yapılır, uygulama iPhone'a TestFlight ile gelir. Bütün adımlar tarayıcıdan yapılır.

Proje iki biçimde derlenebilir:

| Sürüm | İçerik | Ne zaman? |
| --- | --- | --- |
| **Ritim Lite** | Alışkanlıklar, günlük canavar savaşı, ev işleri, zaman günlüğü, Bir an dur, raporlar, bildirimler, yedekleme | Hemen |
| **Ritim (tam)** | Lite'taki her şey ve Ekran Süresi eşik uyarıları ile kullanım raporu | Apple, Family Controls dağıtım iznini onayladıktan sonra |

Bu işlemler bitene kadar Ritim'i hemen kullanmak istersen aşağıdaki **0. adım** ile web sürümünü ana ekrana ekleyebilirsin.

İki sürüm de aynı paket kimliğini (`com.michikaan.ritim`) kullanır. Tam sürüm geldiğinde TestFlight uygulamayı günceller ve günlüğün yerinde kalır.

Kimlikler: Team ID `9S4Q6L72C6`, uygulama `com.michikaan.ritim`, uzantılar `com.michikaan.ritim.monitor` ve `com.michikaan.ritim.report`.

---

## 0. Hemen kullan: ana ekrandaki web sürümü (5 dakika)

Bildirimler ve Ekran Süresi bu sürümde çalışmaz. Geri kalan her şey çalışır. Kayıtlar telefonundaki Safari'de saklanır.

1. Kodu GitHub'a yükle (1. adım).
2. GitHub'da depo → **Settings → Pages**: *Source* olarak **Deploy from a branch**, dal olarak **main** ve klasör olarak **/(root)** seç, sonra **Save**. Ücretsiz GitHub hesabında Pages yalnızca **public** depolarda çalışır. Günlük verilerin depoda değil telefonda durduğu için depoyu açmak kişisel verini paylaşmaz.
3. Bir iki dakika sonra iPhone'da **Safari** ile `https://michikaan.github.io/ritim-ios/` adresini aç.
4. Alttaki **Paylaş** düğmesine dokun, **Ana Ekrana Ekle**'yi seç ve **Ekle**'ye bas. Ritim simgesi ana ekrana gelir ve tam ekran açılır.

TestFlight sürümü gelince web sürümündeki kayıtlarını taşıyabilirsin. Web sürümünde **Profil → Yedeği dışa aktar** ile yedeği indir (Dosyalar → İndirilenler'e kaydedilir), uygulamada da **Profil → Yedekten geri yükle** ile bu dosyayı seç.

## 1. Kodu GitHub'a gönder

Bu klasörün içeriğini `michikaan/ritim-ios` deposuna yükle. Var olan dosyaların yerine geçmeli. Web arayüzünde **Add file → Upload files** ile klasörü sürükleyebilirsin.

## 2. Önce derleme kontrolü (Apple hesabı gerekmez)

1. [codemagic.io](https://codemagic.io) adresinde GitHub hesabınla oturum aç ve `ritim-ios` deposunu ekle. Proje türü olarak **codemagic.yaml** seçeneğini seç.
2. **Start new build → ritim-ios-compile** iş akışını çalıştır.
3. Yeşil biterse kod derleniyor ve uzantılar doğru yerde demektir. Kırmızı biterse **build-full.log** ya da **build-lite.log** dosyasını indirip bana gönder.

## 3. Apple tarafı (bir kez)

**a. Uygulama kimliği.** developer.apple.com → **Certificates, Identifiers & Profiles → Identifiers → +** → *App IDs* → *App*. Açıklamaya `Ritim`, Bundle ID olarak *Explicit* `com.michikaan.ritim` yaz ve kaydet.

**b. App Store Connect kaydı.** appstoreconnect.apple.com → **Apps → + → New App**.
- Platform: iOS
- Ad: App Store genelinde benzersiz olmalı. "Ritim" alınmışsa `Ritim Kaan` gibi bir ad yaz. Ana ekranda yine "Ritim" görünür.
- Dil: Türkçe
- Bundle ID: `com.michikaan.ritim`
- SKU: `ritim-ios`

Uygulamayı yayımlaman gerekmez. TestFlight için bu kayıt yeterli.

**c. API anahtarı.** App Store Connect → **Users and Access → Integrations → App Store Connect API → Team Keys → +**. Rol olarak **App Manager** seç. `.p8` dosyasını indir (yalnızca bir kez indirilebilir). **Issuer ID** ve **Key ID** değerlerini not et.

## 4. Codemagic'te imzalama (bir kez)

1. **Team settings → Integrations → Developer Portal → Connect**. Ad olarak tam olarak `Ritim ASC` yaz, ardından Issuer ID, Key ID ve `.p8` dosyasını ekle.
2. **Team settings → codemagic.yaml settings → Code signing identities → iOS certificates → Generate certificate**. Tür olarak *Apple Distribution* ve `Ritim ASC` anahtarını seç. Sertifika Codemagic'te saklanır.
3. developer.apple.com → **Profiles → +** → *App Store Connect* → `com.michikaan.ritim` → bir önceki adımda oluşan dağıtım sertifikası → ad: `Ritim App Store` → **Generate**.
4. Codemagic → **iOS provisioning profiles → Fetch profiles** → `Ritim App Store` profilini seçip kaydet.

## 5. Ritim Lite'ı telefona al

1. Codemagic → **Start new build → ritim-lite-testflight**. Derleme yaklaşık 15–25 dakika sürer ve sonunda TestFlight'a yüklenir.
2. App Store Connect → uygulaman → **TestFlight → Internal Testing → +** ile bir grup oluştur ve kendini ekle. Apple'ın derlemeyi işlemesi birkaç dakika sürebilir.
3. iPhone'a App Store'dan **TestFlight** uygulamasını kur ve aynı Apple hesabıyla oturum aç. Ritim'i **Yükle** ile kur.

TestFlight derlemeleri 90 gün geçerlidir. Süre dolmadan iş akışını yeniden çalıştırman yeterli. Veriler silinmez.

## 6. Ekran Süresi için Apple onayı (paralel başlat)

Ekran Süresi API'si TestFlight'ta yalnızca Apple'ın **Family Controls (Distribution)** onayıyla çalışır. Onay ana uygulama ve her uzantı için ayrı ayrı istenir ve haftalar sürebilir.

1. **Identifiers → +** ile iki kimlik daha oluştur: `com.michikaan.ritim.monitor` ve `com.michikaan.ritim.report`.
2. Üç kimliğin her birinde **Capabilities → Family Controls (Development)** kutusunu işaretle.
3. Talep formunu doldur: developer.apple.com/contact/request/family-controls-distribution. Üç kimliği de yaz. Kullanım amacı olarak, kişisel üretkenlik uygulamasının seçilen uygulamaların kullanım süresini kullanıcının kendi koyduğu eşiklerle izlediğini ve bildirim gönderdiğini belirt.
4. Onay geldiğinde üç kimlikte de **Family Controls (Distribution)** kutusunu aç. `.monitor` ve `.report` için de *App Store Connect* profili oluştur, `Ritim App Store` profilini yeniden oluştur. Codemagic'te üçünü **Fetch profiles** ile yenile.
5. **ritim-full-testflight** iş akışını çalıştır. TestFlight'taki Ritim güncellenir ve Ekran Süresi düğmeleri görünür.

## İlk kullanım

**Bugün → Bildirimler**: Saat aralığını kaydet ve bildirim iznini ver. Örneğin 09.00–22.00 ve 60 dakika seçersen ilk bildirim 10.00'da gelir. Deneme düğmesi 5 saniye sonrasına bir bildirim planlar.

**Profil (sağ üstte adın) → Yedekleme**: **Yedeği dışa aktar** paylaşım ekranını açar. Yedeği Dosyalar'a ya da iCloud Drive'a kaydet. **Yedekten geri yükle** ile seçtiğin yedek, mevcut günlüğün yerine geçer.

**Ekran süresi** (tam sürüm): Erişime izin ver, uygulamaları tek tek seç, eşikleri belirle ve kaydet. Uyarılar her beş dakikada başlayan, yaklaşık bir saatlik örtüşen aralıklarla izlenir. Aynı uygulama ve eşik için saatte en çok bir bildirim gönderilir.

## Cihaz doğrulaması

1. 5 saniyelik deneme bildirimine kilit ekranından dokun.
2. Bir alışkanlığı birkaç gün işaretle ve satırda "N günlük seri" yazısının çıktığını gör.
3. Yedeği dışa aktar, ardından geri yükle.
4. Tam sürümde bir uygulamaya kısa bir eşik koy, Ritim'den çık ve o uygulamayı kullan. Sonra **Raporlar → Bu dönemin ekran süresini gör** ile süreyi kontrol et.

## Bu sürümdeki değişiklikler

- **Cyberpunk arayüz.** Koyu neon tema, sistem fontu ve teknik mono rakamlar; yeni uygulama simgesi. Arayüz baştan yazıldı; veri biçimi eskisiyle uyumlu, kayıtlar korunur.
- **Günlük canavar savaşı** (ada oyununun yerine). Günün alışkanlıklarının ~%80'ini yaparsan (5'te 4, 4'te 3, 3'te 2) canavar çöker ve ertesi gün bir sonraki bölüme geçersin; her 5. bölüm boss. Yapılan her alışkanlık bir büyü olarak vurur; "başaramadım" dediğinde canavar sana vurur. Kaybedersen ya da günü hiç açmazsan 1. bölüme dönersin, rekor saklanır. Azaltma alışkanlıkları gün temiz biterse gece yarısı vuruş sayılır. Savaş kartı ekranda değilken vuruşlar üstte kısa bir şeritte görünür.
- **"Bugün başaramadım".** Her alışkanlıkta ✗ düğmesi var. Azaltmak istediğin alışkanlıklarda (ör. dışarıdan yemek söyleme) yalnızca kaydığında ✗'e basman yeterli.
- **Seri ve başarı raporu.** Her alışkanlıkta seri (azaltmada "temiz gün"), en iyi seri ve son 30 gün başarı yüzdesi. Raporlar'da gün/hafta/ay için alışkanlık başına yüzde ve gün gün kareler, savaş günlüğü.
- **Kaldırılanlar:** Odak sayacı, Fener Adası/ışık/sandık sistemi ve "Günü kapat / Yarına not bırak". Eski akşam notların raporların günlük ayrıntılarında görünmeye devam eder.
- **Ev işleri sekmesi.** "Haftada 1 kez çarşafları değiştir" gibi işler; haftalık sayaç pazartesi, aylık sayaç ayın başında sıfırlanır; Bugün ekranında en acil işler en üstte.


- **Web modu.** iPhone uygulaması dışında açıldığında günlük Safari'de saklanır, yedek indirilebilir ve ana ekran simgesi gösterilir.

- **Ekran Süresi rapor uzantısı düzeltildi.** Uzantı artık Apple'ın istediği ExtensionKit biçiminde (`Extensions/` klasörü, `EXAppExtensionAttributes`) paketleniyor. Eski biçimde iOS raporu bulamıyor ve ekran boş kalıyordu.
- **Seri ve temiz gün sayacı.** Edinmek istediğin alışkanlıklarda günlük seri gösteriliyor. Tek bir günü kaçırmak seriyi bozmaz, iki gün üst üste kaçırmak bozar. Ölçümlü azaltma hedeflerinde sınırı en son aştığın günden bu yana geçen gün sayısı gösteriliyor.
- **Yedekleme.** Profil ekranından dışa ve içe aktarma yapılabiliyor. Swift tarafı yedeği yazmadan önce doğruluyor.
- **Ritim Lite.** `scripts/make_lite.py`, Ekran Süresi olmadan derlenen bir sürüm hazırlıyor. Bu sürümde Ekran Süresi düğmeleri ve rehberdeki ilgili adım gizleniyor.
- **İmzalı Codemagic iş akışları** (Lite ve tam), artan derleme numarası ve şifreleme beyanı (`ITSAppUsesNonExemptEncryption = NO`).
- Kimlikler `com.michikaan.ritim` olarak ayarlandı, Team ID eklendi.
