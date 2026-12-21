# YouTube Tanıtım Videosu Senaryosu (5-7 Dakika)

1. **Giriş (0:00 - 0:45)**
   - Proje ekibi, teknoloji yığını (PostgreSQL 18, Spring Boot 3.4, JWT, HTML/CSS/JS).
   - `pgAdmin` üzerinde 14 tablo, 5 trigger, 4 stored procedure, 3 view ve örnek veri sayılarını (`24 oda`, `55 misafir`, `236 rezervasyon`) kısaca göster.

2. **Misafir Akışı & Stored Procedure 1 (0:45 - 2:00)**
   - Web arayüzünde `misafir@otel.com / 123456` ile giriş yap.
   - Tarih aralığı seçip boş oda ara (`sp_musait_odalari_getir` ve sezon fiyat toplamını göster).
   - Yeni rezervasyon oluştur, e-posta bildirim sekmesinden kaydı göster.

3. **Çakışan Rezervasyon TRIGGER Gösterimi (2:00 - 3:00)**
   - Aynı oda ve çakışan tarihle ikinci rezervasyonu Postman veya Resepsiyon -> "Telefonla Rezervasyon" üzerinden dene.
   - PostgreSQL `trg_rezervasyon_cakisma_kontrol` (`ERRCODE = 23505` / HTTP `409 Conflict`) uyarısının ekranda çıktığını göster.

4. **Resepsiyon Akışı: Check-in, Ek Hizmet & View'lar (3:00 - 4:30)**
   - `resepsiyon@otel.com / 123456` ile giriş yap.
   - `vw_bugun_giris_cikis_misafirler` listesini göster.
   - Check-in butonuna bas → `vw_oda_durum_son_temizlik` sekmesinde odanın otomatik **DOLU** olduğunu göster.
   - Ek hizmet ekle → `SP2` ile toplam tutarın arttığını göster.

5. **TRANSACTION & ROLLBACK Gösterimi (4:30 - 5:45)**
   - Check-out penceresini aç.
   - **"ROLLBACK Testi (Hata Simülasyonu)"** kutucuğunu işaretle → başlat → hata mesajını göster.
   - Odanın hâlâ **DOLU**, konaklamanın **AKTIF** ve ödemenin kaydedilmediğini doğrula.
   - Şimdi kutucuğu kaldırıp gerçek check-out yap → oda otomatik **TEMIZLIKTE** olur, ödeme kaydedilir.
   - "Temizliği Tamamla" butonuna bas → oda otomatik **BOS** olur.

6. **Yönetici Paneli, Grafikler & IslemLog (5:45 - 6:45)**
   - `yonetici@otel.com / 123456` ile giriş yap.
   - Aylık rapor (`SP3`) ve 12 aylık doluluk/gelir grafiklerini göster.
   - `IslemLog` sekmesinde yapılan rezervasyon/ödeme işlemlerinin trigger tarafından otomatik yazıldığını göster.
   - `/swagger-ui.html` sayfasını açıp kapat.
