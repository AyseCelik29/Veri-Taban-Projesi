# Proje Raporu: Otel Rezervasyon ve Konaklama Yönetim Sistemi

**Ders:** Veritabanı ve Yönetimi  
**Öğrenciler:** Ayşe Çelik (455118), Elif Sudem Kurt (455096)  
**Ders Yürütücüsü:** Arş. Gör. Dr. Hakan Aydın  
**Teknoloji Yığını:** PostgreSQL 18 • Spring Boot 3.4 (Java 21) • JWT (RBAC) • HTML/CSS/JavaScript

---

## 1. ER Diyagramı (Varlık-İlişki Diyagramı)

```mermaid
erDiagram
    OdaTipi ||--o{ Oda : "icerir"
    OdaTipi ||--o{ SezonFiyati : "fiyatlanir"
    Kullanici ||--o| Misafir : "profil"
    Kullanici ||--o| Personel : "profil"
    Misafir ||--o{ Rezervasyon : "yapar"
    Oda ||--o{ Rezervasyon : "rezerve_edilir"
    Rezervasyon ||--o| Konaklama : "donusur"
    Konaklama ||--o{ KonaklamaHizmeti : "icerir"
    EkHizmet ||--o{ KonaklamaHizmeti : "sunulur"
    Konaklama ||--o{ Odeme : "tahsil_edilir"
    Oda ||--o{ TemizlikKaydi : "temizlenir"
    Personel ||--o{ TemizlikKaydi : "temizler"

    OdaTipi {
        int oda_tipi_id PK
        varchar tip_adi UK
        int kapasite
        text aciklama
    }
    Oda {
        int oda_id PK
        varchar oda_numarasi UK
        int oda_tipi_id FK
        int kat
        varchar durum
    }
    SezonFiyati {
        int sezon_fiyati_id PK
        int oda_tipi_id FK
        varchar sezon_adi
        date baslangic_tarihi
        date bitis_tarihi
        numeric fiyat
    }
    Kullanici {
        int kullanici_id PK
        varchar ad
        varchar soyad
        varchar e_posta UK
        varchar sifre_hash
        varchar rol
    }
    Misafir {
        int misafir_id PK
        int kullanici_id FK
        varchar tc_kimlik UK
        varchar telefon
        text adres
        date dogum_tarihi
    }
    Personel {
        int personel_id PK
        int kullanici_id FK
        varchar unvan
        varchar departman
        numeric maas
        date ise_baslama_tarihi
    }
    Rezervasyon {
        int rezervasyon_id PK
        int misafir_id FK
        int oda_id FK
        date giris_tarihi
        date cikis_tarihi
        int kisi_sayisi
        numeric toplam_tutar
        varchar durum
    }
    Konaklama {
        int konaklama_id PK
        int rezervasyon_id FK
        timestamp gercek_giris_tarihi
        timestamp gercek_cikis_tarihi
        numeric toplam_tutar
        varchar durum
    }
    EkHizmet {
        int ek_hizmet_id PK
        varchar hizmet_adi UK
        numeric birim_fiyat
        boolean aktif
    }
    KonaklamaHizmeti {
        int konaklama_hizmeti_id PK
        int konaklama_id FK
        int ek_hizmet_id FK
        int adet
        numeric birim_fiyat
    }
    Odeme {
        int odeme_id PK
        int konaklama_id FK
        numeric tutar
        timestamp odeme_tarihi
        varchar odeme_tipi
    }
    TemizlikKaydi {
        int temizlik_kaydi_id PK
        int oda_id FK
        int personel_id FK
        timestamp temizlik_tarihi
        varchar durum
    }
    IslemLog {
        int log_id PK
        int kayit_id
        varchar tablo_adi
        varchar islem_tipi
        text aciklama
        timestamp tarih
    }
    EpostaBildirim {
        int bildirim_id PK
        varchar alici_eposta
        varchar konu
        text icerik
        varchar durum
        timestamp gonderim_tarihi
    }
```

---

## 2. Normalizasyon Analizi (3NF)

- **1NF (Birinci Normal Form):** Tüm sütunlar atomik değerler taşır; tekrarlayan gruplar veya virgülle ayrılmış listeler yoktur (ör. ek hizmetler `KonaklamaHizmeti` tablosuna ayrılmıştır).
- **2NF (İkinci Normal Form):** Tüm tablolar tekil `SERIAL PRIMARY KEY` kullanır; kısmi bağımlılık bulunmaz. `KonaklamaHizmeti` ara tablosu `adet` ve işlem anındaki `birim_fiyat` bilgisini tutar (fiyat ileride değişse bile geçmiş fatura bozulmaz).
- **3NF (Üçüncü Normal Form):** Geçişli bağımlılıklar ayrıştırılmıştır:
  - Oda tipi adı/kapasitesi `Oda` yerine `OdaTipi` tablosundadır.
  - Kimlik bilgileri (`ad`, `soyad`, `e_posta`, `sifre_hash`, `rol`) `Kullanici` tablosunda tutulmuş, `Misafir` ve `Personel` tabloları `1:1` ilişki ile genişletilmiştir.
  - Tarihe göre değişen fiyatlar `SezonFiyati` tablosundadır.

---

## 3. Veritabanı Nesneleri

### 3.1 Trigger'lar (`database/03_triggers.sql`)
1. `trg_rezervasyon_cakisma_kontrol`: `BEFORE INSERT OR UPDATE ON Rezervasyon` — Aynı odaya çakışan tarih aralığı girildiğinde `ERRCODE = '23505'` fırlatır.
2. `trg_konaklama_oda_durumu`: `AFTER INSERT OR UPDATE ON Konaklama` — Check-in yapıldığında odayı `DOLU` (rezervasyonu `GIRIS_YAPILDI`), check-out yapıldığında odayı `TEMIZLIKTE` (rezervasyonu `TAMAMLANDI`) yapar.
3. `trg_rezervasyon_log` & `trg_odeme_log`: Rezervasyon ve ödeme tablolarındaki her `INSERT / UPDATE / DELETE` işlemini `IslemLog` tablosuna kaydeder.
4. `trg_temizlik_oda_durumu` *(Ek)*: Temizlik kaydı `TAMAMLANDI` olduğunda `TEMIZLIKTE` durumundaki odayı otomatik `BOS` yapar.
5. `trg_sezon_cakisma_kontrol` *(Ek)*: Aynı oda tipi için çakışan sezon fiyat aralığı eklenmesini engeller.

### 3.2 Stored Procedure'ler (`database/04_procedures_views.sql`)
1. `sp_musait_odalari_getir(giris, cikis, oda_tipi_id, p_cursor)`: Çakışması olmayan müsait odaları ve her gecenin sezon fiyatının toplamını döndürür.
2. `sp_konaklama_toplam_tutar_hesapla(konaklama_id, p_toplam_tutar)`: Gecelik sezon fiyatları toplamı + ek hizmetler toplamını hesaplayıp `Konaklama.toplam_tutar` alanını günceller.
3. `sp_aylik_doluluk_gelir_raporu(yil, ay, p_cursor)`: Belirtilen ay için doluluk oranı (%), dolu oda gecesi, tahsilat geliri, rezervasyon ve iptal sayılarını döndürür.
4. `sp_rezervasyon_fiyat_hesapla` *(Yardımcı)*: Rezervasyon öncesi toplam sezon fiyatını hesaplar.

### 3.3 View'lar (`database/04_procedures_views.sql`)
1. `vw_bugun_giris_cikis_misafirler`: Bugün giriş/çıkış yapacak ve aktif konaklayan misafirler.
2. `vw_oda_durum_son_temizlik`: Tüm odaların güncel durumu, son temizlik tarihi ve temizleyen personel.
3. `vw_oda_tipi_gelir_ozeti` *(Ek)*: Oda tipine göre rezervasyon ve gelir dağılımı.

---

## 4. Transaction ve Rollback Yönetimi (Check-out)

`POST /api/konaklamalar/{id}/checkout` metodu `@Transactional(rollbackFor = Exception.class)` içinde tek bir PostgreSQL transaction olarak çalışır:
1. `sp_konaklama_toplam_tutar_hesapla` çağrılarak nihai tutar hesaplanır.
2. `Konaklama` kapatılır (`durum = 'TAMAMLANDI'`, `gercek_cikis_tarihi = NOW()`) → Trigger odayı `TEMIZLIKTE` yapar.
3. Kalan tutar varsa `Odeme` tablosuna kayıt eklenir → Trigger `IslemLog`'a yazar.
4. `simulateError = true` gönderilirse hata fırlatılır ve PostgreSQL **tüm adımları geri alır (`ROLLBACK`)**; konaklama `AKTIF`, oda `DOLU` kalır ve ödeme kaydedilmez.

---

## 5. Test Senaryoları

| No | Senaryo | Beklenen Sonuç |
|----|---------|----------------|
| T1 | Aynı odaya çakışan tarihlerle ikinci rezervasyon | HTTP `409 Conflict` + PostgreSQL `23505` trigger hatası |
| T2 | Farklı sezonları kapsayan 5 gecelik rezervasyon | Her gecenin kendi sezon fiyatının toplamı hesaplanır |
| T3 | Check-in işlemi | `Konaklama` açılır, `Oda.durum` trigger ile `DOLU` olur |
| T4 | Ek hizmet ekleme | `KonaklamaHizmeti` eklenir, `SP2` toplam tutarı artırır |
| T5 | Check-out (`simulateError = true`) | Hata döner; konaklama `AKTIF`, oda `DOLU`, ödeme kayıt sayısı değişmez (`ROLLBACK`) |
| T6 | Check-out (`simulateError = false`) | Konaklama `TAMAMLANDI`, ödeme kaydedilir, oda `TEMIZLIKTE`, `IslemLog` artar |
| T7 | Temizlik kaydı `TAMAMLANDI` | Oda trigger ile `BOS` olur |
| T8 | `MISAFIR` rolü ile `/api/raporlar/aylik` çağrısı | HTTP `403 Forbidden` (JWT RBAC) |

---

## 6. İndeks Karşılaştırması (`database/06_benchmark_indexes.sql`)

Aşağıdaki tabloyu `database/06_benchmark_indexes.sql` betiğini PostgreSQL'de çalıştırdıktan sonra elde edilen gerçek `EXPLAIN (ANALYZE, BUFFERS)` süreleriyle doldurunuz:

| Sorgu | İndekssiz (`ms`) | İndeksli (`ms`) | Plan Değişimi |
|-------|------------------|-----------------|---------------|
| Rezervasyon tarih aralığı çakışma sorgusu | `___ ms` | `___ ms` | `Seq Scan -> Index Scan` |
| Oda numarasına göre arama (`oda_numarasi = '304'`) | `___ ms` | `___ ms` | `Seq Scan -> Index Scan` |
| Misafir e-postasına göre arama (`LOWER(e_posta)`) | `___ ms` | `___ ms` | `Seq Scan -> Index Scan` |

*(Not: Daha belirgin ms farkı görmek için test öncesi `SET enable_seqscan = off;` kullanılabilir veya `Rezervasyon` tablosuna geçici test satırları eklenebilir.)*
