# Ritim’i iPhone’a kurma

Bu paket iOS 17.4 ve üzeri için Xcode projesini içerir. Uygulama arayüzü ve görseller paketin içindedir. Ritim günlük verilerini iPhone’da saklar. Kurulumdan sonra alışkanlıklar, odak, günlük ve raporlar Ritim simgesinden açılır. Eski web sürümünde veya Scriptable’da tutulan günlükler bu yeni kurulumda kendiliğinden görünmez.

## Kendi iPhone’unda çalıştırma

Mac’te iPhone’un iOS sürümünü destekleyen Xcode’u aç. Paketi bir klasöre çıkar ve `Ritim.xcodeproj` dosyasını aç. Proje düzeyinde **Build Settings → RITIM_BUNDLE_PREFIX** değerini hesabına özgü bir kimlikle değiştir. Örneğin `com.seninadinin.ritim` yazabilirsin. Ana uygulama ve iki uzantının kimlikleri bundan türetilir.

**Ritim**, **RitimMonitor** ve **RitimReport** hedeflerinde **Signing & Capabilities → Team** alanında aynı geliştirici ekibini seç. Üç hedef için de Family Controls yetkisini içeren geliştirme profili gerekir. Xcode hesabında bu özelliği kullanamadığını bildirirse Ekran Süresi’ni çalıştırmak için Family Controls destekleyen geliştirici ekibi gerekir.

iPhone’u Mac’e bağla, istendiğinde eşlemeyi onayla ve geliştirme sürümü için iPhone’da Geliştirici Modu’nu aç. Xcode’da **Ritim** şemasını, hedef olarak kendi iPhone’unu seç ve **Run** düğmesine bas. Bir kez kurulduktan sonra Ritim’i telefonundan açabilirsin.

Xcode’a erişimin yoksa bir geliştirici uygulamayı senin için imzalayıp TestFlight üzerinden gönderebilir. TestFlight ve App Store dağıtımı için hesap sahibinin Apple’dan ana uygulama ve iki uzantı için ayrı ayrı Family Controls dağıtım yetkisi alması gerekir.

## İlk kullanım

**Bugün → Bildirimler** ekranında saat aralığını kaydet ve iPhone’un bildirim iznini ver. Örneğin 09.00–22.00 ve 60 dakika seçersen ilk bildirim 10.00’da gelir. Deneme düğmesi beş saniye sonrasına bir bildirim planlar. Bildirime daha sonra dokunsan bile o bildirime ait zaman aralığı açılır.

**Bugün → Ekran süresi** içinden kişisel erişime izin ver. Kategoriyi genişletip istediğin uygulamaları seç, eşiklerini belirle ve seçimi kaydet. Süre uyarıları kapalıyken de seçili uygulamaların gün, hafta veya ay kullanımını **Raporlar → Bu dönemin ekran süresini gör** üzerinden okuyabilirsin. Apple’ın rapor uzantısı kullanım bilgisini cihaz üzerinde gösterir.

Uyarı mantığı, her beş dakikada başlayan ve yaklaşık bir saat süren örtüşen aralıkları kullanır. Aynı uygulamaya ayrı zamanlarda girdiğinde aynı izleme aralığına düşen süreler toplanır. Aralık sınırına yayılan bazı kullanımlar kaçabilir. Ritim aynı uygulama ve aynı eşik için saatte en çok bir bildirim ister. Bildirimin ne zaman gösterileceğini iOS ve telefonun bildirim ayarları belirler.

## Cihaz doğrulaması

Ekran Süresi ve bildirim teslimini doğrulamak için fiziksel iPhone kullan. Önce beş saniyelik deneme bildirimine kilit ekranından dokun. Ardından bir uygulamaya kısa bir eşik ver, Ritim’den çık ve seçilen uygulamayı kullan. Son olarak Ritim’de gün raporuna geçerek kullanımın doğru tarih için görüntülendiğini kontrol et.
