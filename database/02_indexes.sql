-- ============================================================================
-- Otel Rezervasyon ve Konaklama Yonetim Sistemi
-- 02_indexes.sql - Performans Indeksleri
-- ============================================================================
-- Zorunlu indeks alanlari:
--   1. Rezervasyon tarihleri
--   2. Oda numarasi
--   3. Misafir / kullanici e-postasi
-- ============================================================================

-- 1. Rezervasyon tarih araligi ve cakisma kontrolu indeksleri
CREATE INDEX IF NOT EXISTS idx_rezervasyon_oda_tarih
    ON Rezervasyon (oda_id, giris_tarihi, cikis_tarihi);

CREATE INDEX IF NOT EXISTS idx_rezervasyon_durum_tarih
    ON Rezervasyon (durum, giris_tarihi, cikis_tarihi);

CREATE INDEX IF NOT EXISTS idx_rezervasyon_misafir
    ON Rezervasyon (misafir_id, giris_tarihi DESC);

-- 2. Oda numarasi ve durum indeksleri
CREATE INDEX IF NOT EXISTS idx_oda_numarasi
    ON Oda (oda_numarasi);

CREATE INDEX IF NOT EXISTS idx_oda_tip_durum
    ON Oda (oda_tipi_id, durum);

-- 3. Misafir / Kullanici e-posta indeksleri (buyuk/kucuk harf duyarsiz arama dahil)
CREATE INDEX IF NOT EXISTS idx_kullanici_eposta
    ON Kullanici (e_posta);

CREATE INDEX IF NOT EXISTS idx_kullanici_eposta_lower
    ON Kullanici (LOWER(e_posta));

-- 4. Yardimci raporlama ve yabanci anahtar indeksleri
CREATE INDEX IF NOT EXISTS idx_sezonfiyati_tip_tarih
    ON SezonFiyati (oda_tipi_id, baslangic_tarihi, bitis_tarihi);

CREATE INDEX IF NOT EXISTS idx_odeme_tarihi
    ON Odeme (odeme_tarihi);

CREATE INDEX IF NOT EXISTS idx_odeme_konaklama
    ON Odeme (konaklama_id);

CREATE INDEX IF NOT EXISTS idx_temizlik_oda_tarih
    ON TemizlikKaydi (oda_id, temizlik_tarihi DESC);

CREATE INDEX IF NOT EXISTS idx_konaklama_durum
    ON Konaklama (durum);

CREATE INDEX IF NOT EXISTS idx_islemlog_tarih
    ON IslemLog (tarih DESC);
