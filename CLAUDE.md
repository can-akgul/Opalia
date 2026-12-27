# Opalia

iOS native (Swift / SwiftUI) görsel duygu günlüğü: kullanıcı iksir şişelerinden cam küreye renk döküp karıştırarak gününü kaydeder.

**Ürün referansı: `docs/REFERENCE.md`.** Tasarım veya kod kararı vermeden önce ilgili bölümünü oku. Kullanıcının verdiği özgün metindir; kullanıcı istemedikçe değiştirme.

## Aşama kapıları (REFERENCE.md, Bölüm 0)
1. Soru ve netleştirme (bitti, bkz. `docs/DECISIONS.md`)
2. Tasarım çıktısı ve geri bildirim (bitti, `prototype/` altındaki HTML prototip)
3. Geliştirme  ← şu anki aşama, `ios/`. Kullanıcı 27 Aralık 2026'da Swift'e geçişi onayladı.

Widget'lar şimdilik kapsam dışı.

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

## iOS
Yapı kök `README.md` içinde. Klasörler Xcode'a otomatik yansır (senkron gruplar), dosya eklerken `project.pbxproj` değişmez.
Derleme ve ekran turu: `.github/workflows/ios.yml` (PR açılınca ya da elle). macOS dakikaları pahalı; az ve dolu çalıştır.
Yeni arayüz metni eklenince İngilizcesini `ios/Scripts/english.json` içine yaz ve `python3 ios/Scripts/strings.py` çalıştır.

## Prototip
Kütüphanesiz ES modülleri; derleme adımı yok. Çalıştırma: `python3 -m http.server -d prototype 8123`.
Tasarım referansıdır; mantığı `OpaliaCore`a, shader'ları `ios/Opalia/Rendering` altına taşındı.
Ekran testlerinde aynı anda en fazla 3 tarayıcı çalıştır; yazılım GPU'su fazlasında zaman aşımına uğruyor.
