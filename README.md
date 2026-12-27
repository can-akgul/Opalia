# Opalia

Uzay temalı, gizlilik öncelikli görsel duygu günlüğü. Gününü anlatan renkleri iksir şişelerinden cam küreye döker, parmağınla karıştırır ve saklarsın. iPhone, iOS 17+, Swift / SwiftUI / Metal. (Opalia geçici çalışma adıdır.)

## Ekranlar

### Bugün
Şişeye basılı tut, renk küreye aksın; parmağınla karıştır, kaydet. Küre haftalık şeritteki yerine uçar.

| Boş gün | Döküm | Kaydedildi |
|---|---|---|
| ![](docs/screenshots/01-today-empty.jpg) | ![](docs/screenshots/02-pouring.jpg) | ![](docs/screenshots/03-today-saved.jpg) |

### Günün paneli
Küreye dokununca salt okunur açılır. Kalem simgesi notu, dokuyu, müziği ve fotoğrafı düzenlemeye açar; geçmiş günlerde kalem yoktur.

| Bugün, salt okunur | Düzenleme | Geçmiş gün |
|---|---|---|
| ![](docs/screenshots/04-day-panel.jpg) | ![](docs/screenshots/05-day-editing.jpg) | ![](docs/screenshots/18-past-day.jpg) |

### Kütüphane: Takvim
Ay değişince yaprak kıvrılıp tellerin üstünden arkaya döner.

| Ay | Yaprak dönerken | Ayın Küresi | Paylaşım kartı |
|---|---|---|---|
| ![](docs/screenshots/06-calendar.jpg) | ![](docs/screenshots/07-calendar-flip.jpg) | ![](docs/screenshots/08-month-summary.jpg) | ![](docs/screenshots/09-share-card.jpg) |

### Kütüphane: Fanus
Tüm küreler cam fanusta, fizikle. Karıştır, yakınlaştır, takımyıldızına diz, dokunduğun günü aç.

| Fanus | Takımyıldızı |
|---|---|
| ![](docs/screenshots/10-dome.jpg) | ![](docs/screenshots/11-constellation.jpg) |

### Kütüphane: İksirler
Hazır 12 duygu, 5 palet ve kendi iksirlerin.

| Raf | Hazır paletler | Yeni iksir |
|---|---|---|
| ![](docs/screenshots/12-potions.jpg) | ![](docs/screenshots/19-palettes.jpg) | ![](docs/screenshots/13-potion-editor.jpg) |

### Profil ve eşleşme
Seri, açılan dokular, eşleşme ve ayarlar. Eşleşme ekranları örnek veriyle gösterilmiştir; sunucu tarafı henüz yok.

| Profil | Ayarlar | Sisli partner küresi | İngilizce |
|---|---|---|---|
| ![](docs/screenshots/14-profile.jpg) | ![](docs/screenshots/15-settings.jpg) | ![](docs/screenshots/16-partner-veiled.jpg) | ![](docs/screenshots/17-english.jpg) |

Seri, küreler ve partner örnek veridir; uygulama normal açılışta boş başlar ve kayıtlar yalnızca o telefonda durur.

Görüntüler GitHub Actions'taki iPhone 16 Pro simülatöründe, `ios/OpaliaUITests` turu tarafından alınır.

## Yapı

```
ios/
  Packages/OpaliaCore   İş kuralları: renk alanı, döküm, günlük, seri, fanus fiziği. Arayüzden habersiz, Linux'ta da test edilir.
  Opalia/App            Başlangıç, sekmeler ve bağımlılıkların kurulduğu tek yer (AppDependencies)
  Opalia/Features       Today, Day, Library, Summary, Profile. Her biri View + ViewModel
  Opalia/Domain         JournalStore: arşivin ve tercihlerin tek kaynağı
  Opalia/Services       Kayıt, ses, titreşim, hareket, hatırlatma, eşleşme; hepsi protokol arkasında
  Opalia/Rendering      Metal: küre, şişe, raf, fanus ve kıvrılan yaprak
  Opalia/Design         Ortak görsel bileşenler
  OpaliaUITests         Ekran turu
prototype/              Onaylanan HTML tasarım prototipi
```

## Çalıştırma

- **Uygulama:** Xcode 16+ ile `ios/Opalia.xcodeproj`. Gerçek telefon için kendi takımını seçmen yeterli.
- **Çekirdek testleri:** `cd ios/Packages/OpaliaCore && swift test -c release -Xswiftc -enable-testing`
- **Çeviriler:** Türkçe metinler kodda, İngilizceleri `ios/Scripts/english.json` içinde. Metin ekleyince `python3 ios/Scripts/strings.py` çalıştır; eksik çeviriyi söyler.
- **Örnek veriyle açma:** başlatma seçenekleri `-demo`, `-demoToday`, `-demoPairing poured`, `-empty`. Örnek veri diske yazılmaz.
- **Prototip:** `python3 -m http.server -d prototype 8123`

## Henüz yok

- Eşleşme sunucusu ve iCloud yedekleme. İkisi de Apple Developer hesabı gerektiriyor.
- Ana ekran widget'ları.

## Belgeler

- [Ürün ve ekran mimarisi](docs/REFERENCE.md)
- [Kararlar](docs/DECISIONS.md)
