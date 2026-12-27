# Opalia

iOS native (Swift / SwiftUI) görsel duygu günlüğü: kullanıcı iksir şişelerinden cam küreye renk döküp karıştırarak gününü kaydeder.

**Ürün referansı: `docs/REFERENCE.md`.** Tasarım veya kod kararı vermeden önce ilgili bölümünü oku. Kullanıcının verdiği özgün metindir; kullanıcı istemedikçe değiştirme.

## Aşama kapıları (REFERENCE.md, Bölüm 0)
1. Soru ve netleştirme  ← şu anki aşama
2. Tasarım çıktısı ve geri bildirim
3. Geliştirme

Kullanıcı tasarımı açıkça "başla / onaylıyorum" diyerek onaylamadan üretim kodu yazma. Aşama değişince bu bölümü güncelle.

## Değişmez kurallar
- "Opalia" geçici isimdir; görünen marka adı tek noktadan değiştirilebilmeli.
- Login / üyelik ekranı yok.
- Özellik bazlı modüler yapı, OOP ve SOLID.
- Not, fotoğraf ve duygu isimleri eşleşilen partnere asla gönderilmez.
- Renkler düz ortalamayla karıştırılmaz; aynı küre her açılışta aynı deseni gösterir.
- Geçmiş günler düzenlenemez, yalnızca görüntülenir veya silinir.

## Ortam
Bu depo Linux'ta açıldı; burada Swift ve Xcode yok. iOS derlemesi, simülatör ve imzalama macOS gerektirir.
