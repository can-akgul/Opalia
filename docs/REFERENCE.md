# Ürün ve Ekran Mimarisi Kickoff Promptu — Opalia (Geçici Çalışma Adı)

> **Not:** *Opalia* şimdilik geçici (dummy) çalışma adıdır, ileride değişebilir. Uygulama içinde görünen marka adını kolayca tek noktadan değiştirilebilecek şekilde kurgula.

## 0. Çalışma Süreci ve Zorunlu Onay Kapıları (ÖNCE BUNU OKU)
**Bu mesajdan sonra KESİNLİKLE doğrudan kod yazmaya başlama.** Aşağıdaki 3 aşamalı sırayı birebir takip et:

1. **Aşama 1 — Soru ve Netleştirme:** Uygulamanın tasarımına veya koduna geçmeden önce aklına takılan tüm belirsizlikleri, etkileşim ayrıntılarını, kenar durumlarını ve tercih gerektiren noktaları bana net, maddeli sorular halinde sor. Cevaplarımı bekle.
2. **Aşama 2 — Önce Tasarım Çıktısı & Feedback:** Sorularımı yanıtladıktan sonra **hiçbir üretim kodu yazmadan önce** ekran tasarımlarını, görsel bileşen/durum maketlerini ve etkileşim akışlarını (özellikle aşağıdaki 3 odak alanı için) çıkar ve benden geri bildirim iste. Revizyonlarım tamamlanıp açıkça *"başla / onaylıyorum"* diyene kadar kodlamaya geçme.
3. **Aşama 3 — Uygulama ve Geliştirme:** Tasarım onaylandıktan sonra geliştirme fazlarına geç.

---

## 1. Platform ve Mimari Yaklaşım
Bu uygulama **iOS native (Swift / SwiftUI)** olarak geliştirilecek. Kod ve ekran yapısı, **OOP ve SOLID** ilkelerine uygun, özellik bazlı modüler ve temiz bir mimari yaklaşımla kurgulanacak. Teknik altyapı kararlarını (veri saklama, grafik/renk karışımı, 3D görünüm, animasyon ve eşleşme senkronizasyonu) en temiz ve performanslı biçimde sen belirle. Bu dokümanın odağı **tasarım dili, ekran mimarisi, durumlar ve kullanıcı deneyimi akışıdır.**

* **Login / Üyelik Ekranı YOKTUR:** Uygulamada e-posta/şifre kaydı, kullanıcı adı seçimi veya *"Giriş Yap"* kapısı bulunmaz. Apple ekosisteminde zaten varsayılan olarak mevcut olan cihaz/iCloud kimliği arka planda sessizce kullanılır; kullanıcı uygulamayı ilk açtığında hiçbir engel görmeden doğrudan deneyime girer.

---

## 2. Öncelik ve Odak Sırası (En Çok Özen Gösterilecek 3 Alan)
Tasarım işçiliğinin, iterasyonların ve kalite çıtasının asıl yoğunlaşacağı **3 çekirdek sütun** sırasıyla şunlardır:

1. **Küre Doldurma Deneyimi (Pour & Swirl + Düzenleme):** Uygulamanın imza anı. Şişeden sıvı dökme hissi, parmakla sarmal karıştırma, renklerin birbirini çamurlaştırmadan akışı, ses/dokunsal geri bildirim ve gün içi oran düzenleme paneli en yüksek kalitede tasarlanmalıdır.
2. **Küre Renk Paletleri (Duygu–Renk Bağı & Özelleştirilebilir Kütüphane):** Renklerin rastgele değil, her birinin taşıdığı duygusal karşılıkla bilinçli bir bağ kuracak şekilde kurgulanması. Varsayılan olarak bizim sunduğumuz dengeli ve yüksek kontrastlı kütüphane hazır gelir; kullanıcı dilediği gibi değiştirebilir, silebilir veya yenilerini ekleyebilir.
3. **Takvim Deneyimi (Aylık / Yıllık, Özet Küreler & 3D Fanus):** Biriken günlük kürelerin görsel ödüle dönüştüğü ana ekran. Ay ve yıl ızgaraları, `Haftanın / Ayın / Yılın Küresi` özetleri, geçmiş gün kilidi (`Salt okunur` + `Kaydı Sil`) ve 360° döndürülebilen, jiroskoplu `3D Fanus` görünümü kusursuz okunmalıdır.

*(Eşleşme, Profil ve Widget'lar bu 3 çekirdek deneyimi tamamlayan destekleyici katmanlardır; ana odak her zaman yukarıdaki üç sütundadır.)*

---

## 3. Ürün Özeti ve Tasarım İlkeleri
**Opalia**, uzay temalı, gizlilik öncelikli bir **görsel duygu günlüğü ve kozmik küre koleksiyonu** uygulamasıdır. Kullanıcı her gün uzun yazı yazma baskısı olmadan, **iksir şişelerinden cam bir küreye renk döküp karıştırarak** ruh halini kaydeder; günlük küreler zamanla haftalık, aylık ve yıllık kozmik kürelere dönüşür. İsterse sevgilisi veya tek bir yakın arkadaşıyla özel olarak eşleşip günlük kürelerini karşılıklı paylaşır ve **Ortak Küre** biriktirir.

* **10 saniyelik sessiz ritüel:** Ana akış (dök → karıştır → kaydet) saniyeler içinde tamamlanır. Not, müzik ve fotoğraf her zaman isteğe bağlıdır.
* **Boyama kaygısı yok ("Dök ve Karıştır"):** Serbest fırça çizimi yoktur; mantar tıpalı iksir şişesini eğip küreye sıvı dökme ve parmakla sarmal karıştırma kullanılır. Her sonuç kendiliğinden estetik görünür.
* **Sade ve odaklı kimlik:** Yapay zeka sohbeti, maskot, alışkanlık listesi, takvim/sağlık verisi okuma, antrenman planı, çoklu sosyal ağ ve giriş/üyelik ekranı yoktur.
* **Gerçek gizlilik:** Yazılı notlar, fotoğraflar, kullanıcının özel duygu isimleri ve tüm arşiv yalnızca cihazda kalır. Eşleşme aktifse karşı tarafa sadece küreyi oluşturmaya yeten renk/oran/doku özeti, varsa şarkı/ortam sesi seçimi ve tarih bilgisi gider.
* **Suçluluksuz süreklilik:** Kaçırılan günler ceza veya kırmızı uyarı değil, sessiz ve buzlu/uyuyan boş küreler olarak görünür. Motivasyon, yeni küre dokularının açılması ve çift arasındaki bağ döngüsüyle kurulur.

---

## 4. Varsayılan Duygu–Renk Kütüphanesi (Özelleştirilebilir)
Uygulama boş başlamaz; **duygu psikolojisi ve renk algısı arasında doğal bağ kuran**, uzay arka planında birbiriyle uyumlu ve çamurlaşmadan karışan **8'li bir varsayılan iksir paleti** ile gelir. Kullanıcı her varsayılan iksirin **adını, rengini, doygunluk/kontrast ayarını değiştirebilir**, istemediğini arşivleyebilir veya tamamen kendi isimleriyle (ör. *Tatlı Telaş*, *Derin Odak*, *Gece Huzuru*) yeni iksirler ekleyebilir. *(Ters Yüz / Inside Out gibi dış film şablonlarına bağlı kalınmaz.)*

| Varsayılan Duygu | Renk Ailesi (Örnek Ton) | Duygu–Renk Bağı |
| :--- | :--- | :--- |
| **Neşe** | Sıcak Altın Sarısı (`#FFD24C`) | Aydınlık, enerji, umut ve iç ısıtan canlılık |
| **Heyecan** | Canlı Mercan Kırmızısı (`#FF5F6D`) | Hareket, tutku, coşku ve yükselen nabız |
| **Sakin** | Derin Kobalt Mavisi (`#3D8BFF`) | Dinginlik, zihinsel denge ve ferah nefes |
| **Huzur** | Zümrüt Yeşili (`#2ED6A1`) | Güven, yenilenme, doğal rahatlama |
| **Odak** | Parlak Camgöbeği (`#22D3EE`) | Berraklık, keskinlik ve akış halinde olma |
| **Sevgi / Bağ** | Sıcak Gül Pembesi (`#FF72B6`) | Yakınlık, şefkat ve duygusal sıcaklık |
| **Yorgun** | Yumuşak Lavanta Moru (`#9B6DFF`) | Ağırlaşma, gün sonu dinginliği ve gevşeme |
| **Dalgın / Melankoli** | Dumanlı Gece Mavisi (`#6E7CA0`) | İçe dönüş, nostalji ve sessiz düşünce hali |

* **Aynı palet üzerinde alternatif hisler:** Tasarım aşamasında bu 8'li çekirdek paletin yanında kullanıcı isterse tek dokunuşla seçebileceği **yardımcı renk paleti önizlemeleri** de (ör. *Canlı Kozmik*, *Yumuşak Pastel*, *Derin Gece*) önerilebilir.
* **Karışım kuralı:** Küre içinde birden fazla renk birleştiğinde düz ortalama alınarak çamurlu gri/kahverengi çıkarılmaz; her rengin doygunluğu korunarak organik katman/sarmal halinde yan yana akıtılır (özet kürelerde en baskın 3–4 renk kullanılır).

---

## 5. Görsel Dil ve Dream Games Seviyesi İşçilik
Arayüz, **Dream Games** oyunlarındaki (*Royal Match* vb.) malzeme kalitesini, optik netliği ve dokunsal tepkiyi **sakin, lüks ve huzurlu bir uzay temposuna** uyarlar.

* **Sakin arka plan, patlayan ön plan:**
  * Arka plan göz yormayan, düşük doygunluklu derin gece laciverti / uzay siyahı, çok yumuşak mor-lacivert nebula geçişleri, minik yıldızlar ve soluk takımyıldızı çizgilerinden oluşur.
  * En yüksek renk doygunluğu, keskin cam yansıması ve çift katmanlı kristal kenar konturu yalnızca **kürelerde, iksir şişelerinde ve birincil aksiyon butonlarında** kullanılır.
* **Bütüncül renk hiyerarşisi:**
  * **Altın sarısı:** Aktif sekme, günün/ayın vurgusu, seri rozetleri, eşleşme sinyali ve ana aksiyon butonları (`Kaydet`, `Davet Paylaş`).
  * **Kobalt mavisi:** Sakin ikincil vurgular ve koyu cam panellerdeki derinlik tonları.
  * **Mercan kırmızısı:** Yalnızca geri dönüşsüz yıkıcı işlemlerde (`Kaydı Sil`).
  * **Zümrüt / camgöbeği:** Gizlilik rozeti ve güven işaretleri.
* **Pahlı (beveled) cam kartlar ve basılabilir 3D butonlar:**
  * Düz 1 px gri çerçeveli kutular kullanılmaz. Koyu yarı saydam cam kartlarda **üst kenarda ince iç parlama**, çevrede **zarif şampanya/altın metalik kenar** ve altında yumuşak derinlik gölgesi bulunur.
  * Ana altın butonların üst yüzünde parlaklık, alt kenarında koyu altın kalınlık şeridi (3D dudak) vardır; dokunulduğunda hafifçe aşağı çöküp yumuşak titreşimle geri gelir.
* **Optik tipografi:** Tarih, yüzde oranları (`%45`) ve seri sayılarında yuvarlak, tok, yüksek kontrastlı ve hizası bozulmayan (sabit genişlikli) rakamlar kullanılır.
* **Hareket ve dokunsal his (Juice):**
  1. **Şişede beklenti ve yaylanma:** Şişeye basılı tutunca milisaniyelik kalkış/eğilme ile döküm başlar; bırakınca esnek yaylanma hareketiyle rafına *"tık"* diye oturur.
  2. **Canlı döküm ve karıştırma:** Parlayan sıvı akışı, mikro ışık parçacıkları, yumuşak cam/sıvı sesi, hafif titreşim ve parmak sürüklemesiyle organik galaksi/mermer sarmalı.
  3. **Kayıt uçuş animasyonu:** `Kaydet`e basıldığında Günün Küresi hafifçe büyüyüp altın halka parlatır, küçülerek eğrisel bir yörüngede üstteki 7 günlük şeritteki bugünkü yuvasına uçar; seri sayısı küçük bir zıplamayla güncellenir (`12 → 13`).
  4. **Meta-küre birleşimi:** `Haftanın Küresi`, `Ayın Küresi` veya `Yılın Küresi` açıldığında/güncellendiğinde ilgili küreler merkeze çekilip dönerek tek bir özet küreye dönüşür.
  5. **3D Fanus çarpışma hissi:** Telefon eğildiğinde küreler birbirine çarparak yuvarlanır; temas anında hafif cam tıngırtısı ve mikro titreşim verir.
  6. **Sessiz işaretler:** Yanıp sönen rozetler, sürekli zıplayan ikonlar ve gürültülü konfeti/fanfar kullanılmaz. Yeni etkileşimler kırmızı sayı balonu yerine yumuşak parlayan sıcak bir altın nokta ile gösterilir.
* **Tutarlı prosedürel sanat:** AI üretimi rastgele illüstrasyonlar yerine tamamı aynı cam, ışık ve kenar kurallarını paylaşan tutarlı küre ve şişe tasarımı kullanılır.

---

## 6. Navigasyon İskeleti
Uygulamanın altında sade, yüzen, pahlı koyu cam görünümlü **3 sekmeli** kapsül navigasyon çubuğu yer alır:

| Sıra | Sekme | İkon | Rolü |
| :---: | :--- | :--- | :--- |
| 1 | **Takvim** | Takvim | **ODAK:** `Aylık`/`Yıllık` küre arşivi, özet küreler ve `3D Fanus` koleksiyonu |
| 2 | **Anasayfa** *(açılış)* | Halkalı gezegen | **ODAK:** Haftalık şerit, Günün Küresi, döküm modu ve hızlı partner geçişi |
| 3 | **Profil** | Astronot kaskı | Özet rozetler, 1'e 1 eşleşme yönetimi, duygu sözlüğü/palet stüdyosu ve ayarlar |

* Alt çubuk yalnızca 3 ana sekmede görünür. Alttan açılan paneller (`Düzenlenebilir`, `Salt okunur`), `İksir Döküm Modu` ve `Kendi Duygu Sözlüğün` gibi odak ekranlarında gizlenir veya kapat/geri aksiyonuyla yönetilir.

---

## 7. Detaylı Ekran Mimarisi

### Ekran 0: İlk Açılış (Login Yok · Yazısız Onboarding)
* Login, kayıt, hesap bağlama veya kaydırmalı tanıtım slaytı **kesinlikle yoktur**.
* Kullanıcı doğrudan yıldızlı `Anasayfa`ya iner. Apple kimliği arka planda sessizce hazır tutulur.
* Ortada boş/yarı saydam kristal bir küre hafifçe parlar, altındaki `İksir Rafı`ndan en sıcak/canlı şişe (ör. `Neşe`) yavaşça nefes alıp söner (pulse) ve üzerinde tek bir kısa ipucu görünür: **`Basılı tut`**.
* İlk küre kaydedilip üst şeride uçtuktan sonra, rahatsız etmeyen tek satırlık bir kartla isteğe bağlı **`Kendi rengini düzenle`** veya **`Birini davet et`** önerisi belirir (tek dokunuşla kapatılabilir).

---

### Ekran 1: Anasayfa (Günlük Küre ve Haftalık Şerit) — *ANA ODAK*
**Yerleşim (yukarıdan aşağıya):**
1. **Üst bilgi çubuğu:**
   * Sol: Güncel tarih (ör. `27 Aralık, Pazar`).
   * Sağ: Günlük seri rozeti (altın alev ikonu + `12`). Eşleşme varsa yanında küçük, sade bir **çift küre düğmesi** (partner küresini doldurduğunda veya ışık gönderdiğinde üzerinde sıcak altın bir nokta yumuşakça parlar).
2. **Haftalık 7 Küre Şeridi (orta üst):**
   * Bulunulan haftanın 7 günü (`Pzt`–`Paz`), ince noktalı bir yörünge çizgisi üzerinde küçük gezegen küreleri olarak dizilir.
   * **Durumlar:** Doldurulmuş gün = renkli mini küre · Bugün = altın halkalı küre · Kaçırılmış geçmiş gün = buzlu/saydam boş küre · Gelecek gün = sönük kesikli çember.
   * **Etkileşim:** Geçmiş bir küreye dokunulunca **Ekran 4 (`Salt okunur` panel)**, bugüne dokunulunca döküm/düzenleme açılır.
3. **Merkez Kahraman — Günün Küresi:**
   * Ekranın tam ortasında büyük, parlak cam yansımalı, çok renkli, isteğe bağlı ince halkalı kozmik küre.
   * **Boş durum:** Yarı saydam boş kristal kabuk içinde hafif yıldız tozu salınır; altında `Dökmek için dokun` yazar.
   * **Dolu durum:** Günün renk sarmalını ve seçili dokusunu (`Parlak Cam`, `Buzlu Kristal`, `Sıvı Altın`) canlı gösterir; altında küçük `Düzenlemek için dokun` kapsülü yer alır.
4. **Hızlı Aksiyon İkon Satırı (kürenin altında):**
   * 4 yuvarlak koyu cam ikon butonu: `Renk & Oran` · `Not Ekle` · `Müzik Ekle` · `Fotoğraf Ekle`.
   * Dolu olan alanın altında küçük altın nokta görünür.

#### Ekran 1A: İksir Rafı ve Döküm Modu (Pour & Swirl) — *ANA ODAK*
*Kullanıcı bugünün küresine döküm yapmak için dokunduğunda devreye giren tam odaklı imza deneyim.*
* **Üst bar:** Sol tarafta tarih + seri rozeti, sağda basılabilir 3D altın **`Kaydet`** butonu (henüz hiç sıvı dökülmediyse pasif).
* **Haftalık şerit:** Aynı 7 kürelik yörünge şeridi üstte sabit kalır; bugün altın halkayla vurgulanır.
* **Merkez döküm sahnesi:**
  * Büyük cam küre ve döküm sırasında üstüne eğilen mantar tıpalı cam şişe.
  * Şişeye basılı tutuldukça parlayan sıvı akışı ve mikro tanecikler küreye dolar; bırakıldığında şişe yaylanarak rafa döner.
  * Kullanıcı dökülen sıvıyı parmağıyla küre üzerinde gezdirerek karıştırıp kendi sarmalını oluşturabilir.
  * **Geri alma / temizleme:** Döküm sırasında rahatça deneme yapabilmek için sade bir son dökümü geri alma veya sıfırlama dokunuşu düşünülür (tasarım aşamasında sorulacak).
  * Kürenin hemen altında **canlı durum kapsülü** (ör. `Dökülüyor... Neşe (%45)`) ve mevcut dağılımı gösteren tek satırlık özet (`Neşe %45 · Sakin %35 · Yorgun %20`).
* **Hızlı ekleme satırı:** Raftan hemen önce 3 kompakt kapsül buton: `Not Ekle` · `Müzik Ekle` · `Fotoğraf Ekle`.
* **Alt kısım — `İksir Rafı`:**
  * Pahlı koyu cam raf içinde yatay kaydırılabilir, varsayılan duygu–renk kütüphanesindeki (ve kullanıcının eklediği) mantar tıpalı cam şişeler; her şişenin altında duygunun adı görünür.
  * Rafın en sağında paleti düzenlemek veya yeni duygu eklemek için **`+`** butonu (**Ekran 6**’yı açar).
  * En altta sade yönlendirme yazısı: `Dökmek için şişeye basılı tut`.

#### Ekran 1B: Günün Küresi Düzenleme Paneli (Alttan Açılan Sheet) — *ANA ODAK*
*Bugünün dolu küresine veya hızlı medya ikonlarına dokunulduğunda alttan kayarak açılan, arka planı hafifçe karartan buzlu cam panel.*
* **Panel başlığı:** Sol tarafta bugünün mini küresi, tarih (`27 Aralık, Pazar`) ve küçük altın tonlu **`Düzenlenebilir`** rozeti; sağda yuvarlak `X` kapatma butonu.
* **Bölüm 1 — `Renkler & Oranlar`:**
  * Başlığın sağında `+ Renk Ekle` butonu (kullanıcının iksir kütüphanesinden renk seçtirir) ve küçük `Şişeden Dök` geçiş bağlantısı (**Ekran 1A**’ya döner).
  * Her ekli renk için: parlak renk noktası + duygu adı + kendi renginde parlayan yuvarlak tutamaklı kaydırıcı + sağda yüzde değeri (`%50`).
  * Kaydırıcı oynatıldığında diğer oranlar toplam `%100` olacak biçimde otomatik dengelenir; renk sola kaydırılarak kaldırılabilir (son kalan renk silinemez).
* **Bölüm 2 — `Not`:** Gömülü koyu cam metin alanı (`Bugün neler hissettin?`).
* **Bölüm 3 — Medya satırı (yan yana 2 eşit buton):** `Müzik Ekle` (şarkı bağlantısı veya yerleşik sakin ortam sesi seçici) ve `Fotoğraf Ekle` (tek fotoğraf ekleme/değiştirme/kaldırma). Dolu olduklarında kısa isim/küçük önizleme görünür.
* **Alt aksiyon:** Tam genişlikli, basılabilir 3D altın **`Kaydet`** butonu.
* **Gece yarısı kuralı:** Panel açıkken saat `00:00`ı geçerse kayıt öncesi günün kapandığı bildirilir; geçmiş güne dönmüş kayıtlar artık düzenlenemez.

---

### Ekran 2: Takvim (Aylık / Yıllık ve Liste / 3D Fanus) — *ANA ODAK*
**Üst kontrol alanı:**
* Sol: **`Takvim`** başlığı (Liste modunda) veya **`Küre Koleksiyonum`** + özet (`3D Kozmik Fanus · 312 Gün`).
* Sağ üst: **`Liste` | `3D Fanus`** görünüm geçiş anahtarı (aktif olan altın dolgu).
* Hemen altında (Liste modunda): Tam genişlikli, iki eşit barlı **`Aylık` | `Yıllık`** geçiş çubuğu (aktif olan altın dolgulu).
* Dönem seçici satırı: `< Aralık 2026 >` (Yıllık modda `< 2026 >`).

#### Ekran 2A: Aylık Görünüm (Liste) — *ANA ODAK*
* **Takvim kartı:** 7 sütunlu (`Pzt`–`Paz`) ay ızgarası. Her günün altında küçük rakamı bulunur:
  * Kayıtlı gün = o günün minik çok renkli gezegen küresi.
  * Bugün = altın halkayla çevrili küre.
  * Kaçırılan geçmiş gün = suçluluk yaratmayan buzlu/uyuyan boş cam küre.
  * Gelecek gün = sönük kesikli boş çember.
  * Eşleşme aktifse ve her iki tarafın da doldurduğu günlerde kürenin köşesinde minik sıcak bir yıldız noktası yer alabilir.
* **Özet kartı — `Ayın Küresi` (ve `Haftanın Küresi` geçişi):**
  * Pahlı koyu cam kart; solda o ayın en baskın 3–4 renginden oluşan büyük, parlayan özet küre.
  * Sağda başlık (`Ayın Küresi`), kayıtlı gün sayısı (`25 gün kaydedildi`), küçük altın çerçeveli `Paylaş` butonu (**Ekran 7**’yi açar) ve yatay cam **oran çubuğu** (`%40 Sakin · %35 Neşe · %25 Yorgun`).
  * İnce bir geçişle ilgili haftanın **`Haftanın Küresi`** kartı da aynı düzende görüntülenebilir.
* **Etkileşim:** Geçmiş herhangi bir güne dokunulunca **Ekran 4 (`Salt okunur` panel)**, bugüne dokunulunca **Ekran 1B (`Düzenlenebilir` panel)** açılır.

#### Ekran 2B: Yıllık Görünüm (Liste) — *ANA ODAK*
* **12 ay ızgarası:** Pahlı koyu cam kart içinde **3×4** düzenli hücreler (`Oca`–`Ara`). Her ay kendi kozmik küresi ve altında kısa ay adıyla gösterilir. Mevcut ay altın halkayla vurgulanır.
* **Etkileşim:** Herhangi bir aya dokunulduğunda doğrudan o ayın **Ekran 2A** görünümüne iner.
* **Alt özet kartı — `Yılın Küresi`:** Büyük yıllık küre, kayıtlı gün sayısı (`312 gün kaydedildi`), yatay oran çubuğu ve **`Paylaş`** butonu.

#### Ekran 3: 3D Kozmik Fanus Görünümü — *ANA ODAK*
*Takvim sekmesinden `3D Fanus` anahtarına basıldığında açılan tam kontrol edilebilir koleksiyon sahnesi.*
* **Merkez sahne:** İnce altın kenarlı şeffaf cam bir uzay fanusu içinde biriken günlük kürelerin tamamı.
  * **360° kontrol:** Parmağı sürükleyerek fanus her açıdan döndürülür; iki parmakla veya `- / +` kontrolüyle yakınlaşıp uzaklaşılır.
  * **Fizik ve jiroskop:** Telefon eğildiğinde küreler birbirine çarpıp yuvarlanır, hafif cam tıngırtısı ve mikro titreşim verir.
* **Kontrol şeridi:** `Yakınlaştır (− / +)` · `Fizik & Karıştır` · `Takımyıldızı Bağlantısı` (açıldığında ardışık günler veya benzer baskın duygular ince yıldız çizgileriyle bağlanır).
* **Seçili Küre Önizleme Kartı (alt bölüm):**
  * Fanus içindeki herhangi bir küreye dokunulduğunda küre öne çıkıp altın halkayla parlar.
  * Alttaki kartta tarih (`15 Aralık, Salı`), renk oranları (`%55 Enerji · %30 Sakin · %15 Yorgun`), ekliyse not/şarkı simgeleri ve **`Detayları Gör >`** bağlantısı (**Ekran 4**’ü açar) görünür.

---

### Ekran 4: Geçmiş Gün Detay Paneli (Salt Okunur) — *ANA ODAK*
*Takvimde, haftalık şeritte veya 3D fanusta geçmiş bir güne dokunulduğunda alttan kayarak açılan kilitli görüntüleme paneli.*
* **Başlık:** Seçili günün küresi, tarih (`15 Aralık, Salı`), kilit ikonlu gri **`Salt okunur`** rozeti ve sağda `X` kapatma butonu.
* **`Renkler & Oranlar`:** Kaydırıcı tutamağı **olmayan**, statik yatay doluluk çubukları (`Enerji %55`, `Sakin %30`, `Yorgun %15`). `+ Renk Ekle` ve `Kaydet` butonu **bulunmaz**.
* **Kayıtlı içerikler (yalnızca varsa görünür):** Okunabilir `Not` kartı; altta müzik kapsülü (`Gece Şarkısı`) ve varsa yuvarlatılmış fotoğraf önizlemesi (dokununca tam ekran açılır).
* **Alt alan:** Ortalanmış soluk uyarı: **`Geçmiş günler düzenlenemez.`** ve altında tam genişlikli, koyu mercan kırmızısı çerçeveli **`Kaydı Sil`** butonu (onay adımlı).
* **Silme sonrası:** Gün buzlu boş küreye döner; haftalık/aylık/yıllık özet küreler, seri, 3D fanus ve eşleşmedeki ortak küre otomatik güncellenir.

---

### Ekran 5: Profil, Candle Tarzı Eşleşme ve Ayarlar
* **Başlık:** `Profil`.
* **Profil özet kartı:** Halkalı astronot kaskı amblemi, **`Profilim`**, **`14 Gün Seri`** ve **`84 Küre`** rozetleri ile sıradaki seri dokusuna kalan kısa altın ilerleme çubuğu.
* **Eşleşme Kartı (`Eşleşme` — Ekran 5A / 5B):**
  * **Eşleşmeden önce (5A):** Kopyalanabilir **`Davet Kodun`** (ör. `A7K-92M`), 3D altın **`Davet Paylaş`** ve cam çerçeveli **`Kod Gir`** butonları. Bekleme ve ilk birleşme animasyonu bulunur.
  * **Eşleştikten sonra (5B — Candle tarzı 4 durum):**
    1. *İkiniz de doldurmadınız:* İki sönük boş yörünge küresi (`"Bugün ilk küreyi kim dökecek?"`).
    2. *Sadece sen doldurdun:* Senin küren parlar, partnerinki bekleniyor (`"Partnerin bekleniyor..."`) + sessiz altın yıldız dalgası yollayan **`Işık Gönder`** butonu.
    3. *Sadece partnerin doldurdu:* Partnerinin küresi **buzlu/sisli gizemli ışıkla kilitli** durur (`"Partnerin doldurdu · görmek için seninkini tamamla"`) + **`Küreni Doldur`** butonu.
    4. *İkiniz de doldurdunuz:* Sis dağılır; iki küre yan yana açılır, aralarındaki altın yaylardan **`Ortak Küre`** doğar.
    * Altında birliktelik süresi (`Birlikte 42. gün`), `8 gün ortak` serisi, varsa `Bugünün Şarkısı`, `İkimizin Ayı` kısa özeti, `Ana Ekran Widget'ı` önizlemesi ve gizlilik güvence şeridi (`Notların ve duygu isimlerin yalnızca cihazında`).
* **Klasik gruplandırılmış ayarlar kartı:** `Bildirimler` (günde tek yumuşak hatırlatma) · `İksir Koleksiyonu` (**Ekran 6**) · `Tema` (`Uzay`) · `Gizlilik` (`Yalnızca Cihazda` + eşleşmeye giden verilerin şeffaf dökümü) · `Yedekleme` (Apple iCloud üzerinden isteğe bağlı yedekleme anahtarı) · `Hakkında`.

---

### Ekran 6: Duygu Sözlüğü, Renk Paletleri ve Seri Dokuları (`İksir Koleksiyonu`) — *ANA ODAK*
*`İksir Rafı`ndaki `+` butonundan veya `Profil > İksir Koleksiyonu` satırından açılan ekran.*
* **Üst bar:** **`Kendi Duygu Sözlüğün`** (alt metin: *Hazır paletle başla, kendi hissini ve rengini yarat*) ve sağda **`Tamam`**.
* **Varsayılan → Özelleştirilebilir Akış:** Kullanıcı burada bizim verdiğimiz **8'li varsayılan duygu–renk kütüphanesini** düzenleyebilir (isim, renk, doygunluk/kontrast, sıralama veya arşivleme), hazır palet temaları arasında geçiş yapabilir ya da sıfırdan yeni duygu/iksir ekleyebilir.
* **`Duygu İsmi` alanı:** Serbest isim girişi (ör. `Tatlı Telaş`), altında sıra rozeti (`Özel İksir No: 09`).
* **Renk ve Kontrast Stüdyosu:**
  * Sol tarafta canlı **dairesel renk spektrumu** ve altında **`Doygunluk & Kontrast`** kaydırıcısı (`Yüksek Doygunluk · Belirgin Kristal Kenar`).
  * Sağ tarafta anlık güncellenen büyük **Kristal Küre Önizlemesi** ve altta mantar tıpalı cam şişe önizlemesi + **`+ Sözlüğe & Rafa Ekle`** (düzenleme modunda `Değişiklikleri Kaydet`).
* **`Benim İksirlerim` rafı:** Varsayılan + kullanıcının eklediği tüm iksir şişeleri; dokununca düzenlenir, sıralanır veya arşivlenir. *(Mevcut bir iksir arşivlenirse geçmiş kürelerde görünmeye devam eder ama döküm rafından kalkar; varsayılan palete tek dokunuşla sıfırlama seçeneği sunulur.)*
* **`Seri Dokuları` bölümü:**
  * Mevcut seri rozeti ve sıradaki hedefe kalan tek altın ilerleme çubuğu.
  * 3 önizleme kartı: **`Parlak Cam`** (`Açık`), **`Buzlu Kristal`** (`7 gün`) ve **`Sıvı Altın`** (küçük metalik kilit rozetli canlı önizleme, `30 gün`).

---

### Ekran 7: Paylaşım Kartı ve Ana Ekran Widget'ları
* **9:16 Dikey Paylaşım Kartı (`Haftanın`, `Ayın` veya `Yılın Küresi`):** Uzay zemini, büyük özet küre, dönem başlığı (`Aralık 2026`), yatay renk oran çubuğu ve isteğe bağlı şarkı bilgisi (özel not, fotoğraf ve istenirse duygu isimleri gizlenebilir).
* **Ana Ekran Widget'ları:** Tekli (`Günün Küresi`) ve Çiftli (`Sen` ve `Partnerin` yan yana / sisli gizem küresi / birleşmiş `Ortak Küre`). Dokununca doğrudan ilgili ekrana açılır.

---

## 8. Önemli Ekran Kuralları ve Uç Durumlar
* **Login yok:** Uygulama ilk saniyede doğrudan `Anasayfa`ya açılır; kimlik/yedekleme ihtiyacı Apple’ın varsayılan altyapısıyla arka planda sessizce çözülür.
* **Renk oranı dengesi:** `Renkler & Oranlar` panelinde oranlar her zaman toplam `%100`e tamamlanır.
* **Geçmiş gün kilidi:** Geçmiş günler (`Salt okunur`) asla düzenlenemez, yalnızca görüntülenebilir veya onay sonrası silinebilir.
* **Çamurlaşma yasağı:** Çok renkli günlük kürelerde ve `Haftanın / Ayın / Yılın / Ortak` özet kürelerinde düz ortalama yerine baskın 3–4 renk yan yana sarmal olarak akıtılır; aynı küre her açıldığında aynı deseni gösterir.
* **Özel etiket gizliliği:** Varsayılan dışındaki özel duygu adları (ör. *"Tatlı Telaş"*), yazılı notlar ve fotoğraflar eşleşen partnerin ekranında **hiçbir zaman görünmez**; partner yalnızca renkleri, oranları, dokuyu ve varsa paylaşılan şarkıyı görür.
* **Çevrimdışı ve boş durumlar:** Tüm günlük döküm, takvim, duygu sözlüğü ve 3D fanus internetsiz eksiksiz çalışır. Yeni kullanıcı için boş ekranlar soğuk görünmez; davetkâr uzay sahnesi ve tek satırlık kısa yönlendirme gösterilir (`"İlk küreni döktüğünde evrenin dolmaya başlayacak"`).
* **Silme sonrası güncelleme:** Geçmiş bir gün silindiğinde tüm özet küreler, seri bilgisi, 3D fanus ve eşleşmedeki `Ortak Küre` otomatik yenilenir.

---

## 9. Şimdi Senden Beklediğim İlk Adım
Yukarıdaki **Bölüm 0** gereği **kod yazma**. Önce:
1. Aklına takılan, netleşmesi gereken tüm tasarım ve UX sorularını (özellikle **küre doldurma mekaniği**, **duygu–renk paleti kuralları** ve **takvim / 3D fanus davranışı** üzerine) kısa ve karar vermemi kolaylaştıracak seçenekli maddeler halinde sor.
2. Cevaplarımı aldıktan sonra nasıl bir **tasarım önizleme / feedback paketi** (ekran maketleri, durum geçişleri ve renk/palet karşılaştırmaları) sunacağını kısaca özetle.
