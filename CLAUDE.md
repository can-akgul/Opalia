# Opalia

iOS native (Swift / SwiftUI) görsel duygu günlüğü: kullanıcı iksir şişelerinden cam küreye renk döküp karıştırarak gününü kaydeder.

**Ürün referansı: `docs/REFERENCE.md`.** Tasarım veya kod kararı vermeden önce ilgili bölümünü oku. Kullanıcının verdiği özgün metindir; kullanıcı istemedikçe değiştirme.

## Aşama kapıları (REFERENCE.md, Bölüm 0)
1. Soru ve netleştirme (bitti, bkz. `docs/DECISIONS.md`)
2. Tasarım çıktısı ve geri bildirim  ← şu anki aşama, `prototype/` altındaki HTML prototip
3. Geliştirme

Kullanıcı tasarımı açıkça "başla / onaylıyorum" diyerek onaylamadan üretim kodu yazma. Aşama değişince bu bölümü güncelle.

**Kararlar: `docs/DECISIONS.md`.** REFERENCE.md ile çelişirse kararlar geçerlidir.

## Değişmez kurallar
- "Opalia" geçici isimdir; görünen marka adı tek noktadan değiştirilebilmeli.
- Login / üyelik ekranı yok.
- Özellik bazlı modüler yapı, OOP ve SOLID.
- Not, fotoğraf ve duygu isimleri eşleşilen partnere asla gönderilmez.
- Renkler düz ortalamayla karıştırılmaz; aynı küre her açılışta aynı deseni gösterir.
- Geçmiş günler düzenlenemez, yalnızca görüntülenir veya silinir.

## Ortam
Bu depo Linux'ta açıldı; burada Swift ve Xcode yok. iOS derlemesi, simülatör ve imzalama macOS gerektirir.

## Prototip
Kütüphanesiz ES modülleri; derleme adımı yok. Çalıştırma: `python3 -m http.server -d prototype 8123`.
`js/field.js` (renk alanı) ve `js/pour.js` (döküm) görünümden bağımsızdır ve Swift'e taşınacak mantıktır; `js/orbgl.js`, `js/bottlegl.js` ve ortak `js/light.js` içindeki shader'lar Metal'e çevrilecek. Gökyüzünü `js/sky.js` çizer.
Ekran testlerinde aynı anda en fazla 3 tarayıcı çalıştır; yazılım GPU'su fazlasında zaman aşımına uğruyor.
