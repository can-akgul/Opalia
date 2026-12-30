# Kararlar

`REFERENCE.md` özgün metindir; ikisi çelişirse bu dosya geçerlidir. Tarih: 27 Aralık 2026.

## Geliştirme
- Tasarım önce HTML prototipte (`prototype/`) oturtulur, onaydan sonra SwiftUI'a geçilir.
- Kullanıcı 27 Aralık 2026'da Swift'e geçişi onayladı. iOS derlemesi ve ekran görüntüleri GitHub Actions'ta macOS üzerinde yapılır. Apple Developer hesabı olacak.
- Widget'lar 28 Aralık 2026'da kapsama alındı (bkz. Widget'lar).
- Öncelik küredir. `REFERENCE.md` içindeki sayılar ve örnek duygu adları temsilidir, bağlayıcı değildir.

## Küre doldurma
- Küre her zaman %100 sayılır; yüzdeler dökülen miktarların birbirine oranıdır. Az dökülmüş küre de kaydedilir, kayıtta dolar.
- Döküm yavaş başlar, basılı tuttukça hızlanır. Kısa dokunuş bir damla bırakır.
- Bir kürede en fazla 6 renk.
- Parmakla karıştırma kaydedilir; ama akışkan simülasyonu yoktur, yalnızca küçük bir kaydırma ızgarası (24×24) saklanır.
- Renk yalnızca şişeden dökülerek eklenir; oran kaydırıcısı yoktur.
- Bugünün küresi onayla silinebilir; gün bitmeden yeniden dökülebilir.
- Geri al: dokununca bir adım, basılı tutunca onayla sıfırlar.
- 00:00'da kaydedilmemiş döküm başladığı güne otomatik kaydedilir ve kilitlenir. (iOS'ta var, prototipte yok.)

## İlk açılış
- `REFERENCE.md` yazısız bir açılış istiyordu; kullanıcı 28 Aralık 2026'da soru soran, öğretici bir açılış istedi. Hesap ve üyelik yine yok.
- Önce ad, sonra yaş sorulur; ikisi de geçilebilir. Yalnızca cihazda durur, partnere gitmez. Yaş doğum yılı olarak saklanır ve şimdilik hiçbir yerde kullanılmaz. Ad, sorularda ve Bugün ekranında geçer, Profil'den değiştirilir.
- Sonra ilk küre gerçek döküm ekranında birlikte doldurulur: ilk duygu, ikinci duygu, karıştırma, kaydetme. Adımlar düğmeyle değil, hareket yapılınca ilerler; ikinci duygu ve karıştırma geçilebilir. Vazgeçmek anlatımı bitirir.
- Yarıda kapanırsa kaldığı yerden sürer, arşivinde küre olan kullanıcıya hiç gösterilmez.

## Duygu ve renk
- 12 varsayılan duygu: Neşe, Heyecan, Umut, Sevgi, Gurur, Huzur, Odak, Yorgun, Özlem, Üzgün, Kaygı, Öfke. Tonlar ve gerekçeler: `prototype/js/palette.js`.
- "Sakin", Huzur ile birleşti. "Dalgın / Melankoli", Özlem ve Üzgün olarak ayrıldı.
- 5 hazır palet: Canlı Kozmik, Yumuşak Pastel, Derin Gece, Kutup Işığı, Gün Batımı. Yalnızca elle düzenlenmemiş varsayılan iksirleri değiştirir.
- Küreler iksirlerine bağlıdır: bir iksirin rengi veya adı değişince ya da palet değiştirilince, geçmiş küreler, özetler ve fanus da yenilenir (28 Aralık 2026; önceden değişmiyordu). Desen, oranlar, not ve fotoğraf aynı kalır. Diskteki kayıt döküldüğü günkü rengi korur; palet geri alınınca eski görünüm kayıpsız döner.
- Özel renk serbesttir; çok koyu ve gri tonlar okunacak kadar parlatılır, benzer renkte uyarı çıkar.
- 12 renk, renk körlüğünde yalnızca renkle ayrılamaz. Bu yüzden 4 şişe silueti var ve duygu adı hep görünür.
- Doku her gün için ayrı seçilir, son seçilen hatırlanır. Açılan doku seri bozulunca kapanmaz.

## Görünüm
- Zemin siyaha yakın gece göğü: çapraz Samanyolu, koyu toz damarları, sıcak çekirdek. Görsel dosyası yok, kodla çizilir (`prototype/js/sky.js`).
- Mor gradyan kullanılmaz. Arayüz nötr koyu gri ve altın vurgudur; renk kürelerden ve şişelerden gelir.
- Sıvılar düz boya değildir: aynı rengin gölgeli ve ışık almış tonları, ince sim. Parıltı ölçülü kalır.
- Şişeler ve küre 3D görünür (ışık, kırılma, yansıma). Küre önceki boyutun %80'idir; boş küre berrak camdır.
- Küre ışıklı iksirdir, opak misket değil (30 Aralık 2026; prototipte eski hali duruyor). Renkler keskin şeritlerle değil sulu boya gibi yumuşak geçer, kesiştikleri yerde ışık gibi toplanır; sıvı yarı saydamdır, içindeki toz tanecikleri seçilir. Desen ve oranlar değişmedi.
- Kürede pencere yansıması yoktur: üst solda ince bir hilal, çeperde opal bir kenar. Pencere yansıması şişelerde, pirinçte ve fanusun kendi camında kalır.
- Dolu küre, baskın üç duygunun rengiyle arkasına geniş ve yumuşak bir ışık yayar.
- Fanustaki küçük küreler canlı renkli cam incilerdir: içten ışır, çeperi kendi renginde derinleşir, üstünde küçük yumuşak bir ışık durur. Solgun ve buğulu hali denendi, beğenilmedi (30 Aralık 2026).
- Parmak durunca ya da kalkınca sıvı yarım saniye kadar süzülerek durur; kaydedince hemen durur.
- Alttan açılan panel ekranın yarısına kadar çıkar (kısa ekranda %58), koyu renktir.
- Ana ekran sade açılır: hafta şeridi ve ortada küre. Gün boşken raf görünmez; küreye ya da "Ekle"ye dokununca, takvimden bugüne basınca veya hatırlatma bildirimiyle gelince açılır. Vazgeçince sade ekrana dönülür. Not, doku, müzik ve fotoğraf küreye dokununca açılan panelde.
- Panel önce salt okunur açılır: renkler, not, müzik, fotoğraf. Çöp kutusunun yanındaki kalem düzenlemeyi açar; kalem yalnızca bugünde görünür. Değişiklikler anında kaydedilir. (Prototipte eski hali duruyor.)

## Kütüphane (eski Takvim sekmesi)
- Üç bölüm: Takvim, Fanus, İksirler. İksirler katlı ceviz rafta durur; adları rafın ön kenarındaki kâğıt etiketlerdedir. Hazır paletler ayrı bir panelde açılır, arkadaki raf canlı değişir.
- Fanus ceviz ve pirinç bir kaideye oturur; plakasında dönem yazar.
- Takvim koyu yapraklı, pirinç telli bir masa takvimidir. Ay değişince yaprak kıvrılıp arkaya atılır.
- Yıllık takvim görünümü yok. Haftanın ve Ayın Küresi takvimin altında kalır.
- Döküm rafı iki sıradır: üstte ceviz üzerinde iyi gelenler (Neşe, Heyecan, Umut, Sevgi, Gurur, Huzur, Odak), altta abanoz üzerinde zorlayanlar (Yorgun, Özlem, Üzgün, Kaygı, Öfke). Sıralara başlık yazılmaz. İksirin sırası düzenleme panelindeki "Alt raf" ile değişir.
- Her sıra kendi başına yana kayar; kenardaki şişe yarım görünür. Kayarken şişeler salınır, sıvının yüzeyi yatay kalıp çalkalanır. Parmak yana giderse raf kayar, yerinde durursa 0,12 saniye sonra döküm başlar.
- Döküm rafına en fazla 14 iksir sığar.

## Dönem sonu ve paylaşım
- Ay ya da yıl bitince (son gün dolunca veya sonraki ayın ilk haftasında) Bugün ekranında o dönemin küresi önerilir. Bir kez açılan ya da kapatılan öneri geri gelmez; özet takvimin altında kalır. Ay için en az 3, yıl için en az 20 küre gerekir. Yıl aydan önce önerilir.
- Takvimin altında Yılın Küresi de var; yıllık takvim görünümü yine yok.
- Dört çıktı: hikâye kartı, arka plan (telefonun kendi boyu, yazısız, küre saatin altında), poster (dönemin bütün küreleri gökada dizilişinde, 2400 × 3600) ve video (küreler fanusa düşer, başı ile sonu birleşir, 1080 × 1920, sessiz).
- Hepsi telefonda üretilir. Not, fotoğraf ve gün bilgisi hiçbirine girmez.

## Takvim ve fanus
- Fanusun kapsamını kullanıcı seçer: Ay, Yıl veya Tümü.
- Fanus parmakla 360° döner. Küreye dokununca kamera yanına uçar: fanus küreyi öne çevirir, önünü kapatanlar saydamlaşır, küre canlı çizilir. Oklar önceki ve sonraki kayıtlı güne yürür; aynı küreye ikinci dokunuş günü açar, boşluğa dokunmak bütüne döner.
- Takımyıldızı açılınca fizik durur, küreler dizilir; çizgiler ardışık günleri bağlar.
- Özet küreler ilk kayıttan itibaren canlı büyür. Her gün eşit ağırlıktadır; kürede en baskın 4 duygu görünür, kalanı çubukta "Diğer" olur.
- Seri: tek bir boş gün seriyi bitirir, af yoktur. Bugün gün bitene kadar boş sayılmaz. Açılmış dokular kapanmaz. (27 Aralık 2026'da haftalık boş gün hakkı kaldırıldı; prototipte eski kural duruyor.)

## Dokunma ritüeli
- Küreyi okşarken cam uğultusu, sıvı hışırtısı ve hafif titreşim aynı değeri izler: parmağın hızını. Parmak durunca birlikte sönerler. Sesler kodla üretilir, sessiz modda çalmaz.
- Kaydedilen küre haftalık şeridin üstüne yükselir ve yerine "tık" diye düşer. Fanus ilk açıldığında aynı küre tepeden bırakılır ve seçili kalır.

## Widget'lar
- Dört widget: Günün Küresi, Haftanın Küresi, Ayın Küreleri ve İkinizin Küresi. Hepsinin küçük boyu var; hafta (yedi günüyle) ve ikili (sen, ortak, partnerin) orta boyda da durur. Kilit ekranı widget'ı yok.
- Görünüm uygulamayla aynı temadadır ve sadedir: yıldızlı gece zemini, küreler ve en çok tek satır yazı.
- Ayın Küreleri tek küre değil, uygulamadaki takvimin küçüğüdür: dolu gün küre, boş gün sayı, bugün altın halka (28 Aralık 2026).
- Küreleri uygulama çizer ve App Group klasörüne tek bir dosya olarak bırakır; widget yalnızca hazır resmi gösterir. Arşiv ortak klasöre konmaz: dosyada not, fotoğraf, müzik ve duygu adı yoktur. Dosya telefon kilitliyken de okunabilir, iCloud yedeğine girmez.
- Gece yarısı günün küresi, pazartesi haftanınki, ayın birinde ayın takvimi uygulama açılmadan boşalır.
- İkili widget'ta partnerin küresi, kendi küreni doldurana kadar sislidir. Eşleşme arka ucu gelene kadar "Eşleşme yakında" yazar.
- Dokununca: boş gün döküm rafını, dolu gün Bugün'ü, hafta kendi özetini (küre yoksa takvimi), ay takvimi, ikili Profil'i açar.

## Seçiciler
- Sekme çubuğu ve bütün seçiciler (Kütüphane sayfaları, fanus kapsamı, paylaşım biçimi) dokunarak ya da parmağı üstünde gezdirerek kullanılır. Kapsül parmağı izler, yazılar kapsülün örttüğü kadar renk değiştirir, sayfa parmak kalkınca açılır.
- Sayfanın kendisi yana kaydırılmaz: aynı hareket fanusu döndürür, yaprağı çevirir ve küreyi karıştırır.

## İkon
- Koyu zeminde, bir çemberin içinde birbirinin üstünden ve altından geçen iki beyaz kol. Vektör kaynağı `docs/brand/icon.svg`.

## Genel
- Türkçe ve İngilizce. Telefon Türkçeyse Türkçe, değilse İngilizce açılır. (Prototip yalnızca Türkçe.)
- İlk sürüm ücretsiz.
- Eşleşme bitince yeni paylaşım durur, eski Ortak Küreler arşivde kalır.
- Yalnızca iPhone, dikey, koyu görünüm.
- Eşleşme arka ucu henüz yok; uygulama bunu "Eşleşme yakında" diye açıkça söyler. Arşiv iCloud yedeklerine de girmez.
- iCloud yedekleme gelince kapalı başlar; açılırsa gizlilik metni "Cihazında ve kendi iCloud'unda" olur.

## Yapı referansı: Riley (App Store id6758669713)
Kullanıcı ekran yapısının Riley'ye benzemesini istedi; tema ve özellikler Opalia'nındır.
- Alınan yapı: sade, tek odaklı döküm ekranı (solda kapat ve geri al, ortada tarih, sağda kaydet); küresi panelin tepesinden taşan gün detayı ve duygu etiketleri; profilde seri.
- Alınmayan: kedi karakteri, yapay zeka sohbeti, alışkanlık, sağlık/takvim verisi, antrenman, meditasyon. Metin, çizim ve yay biçimli renk seçici de kopyalanmaz.
- `REFERENCE.md`'den farkı: döküm ekranında haftalık şerit gizlenir; geçmiş günde doluluk çubukları yerine etiketler var.
