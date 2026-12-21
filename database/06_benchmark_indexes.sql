-- ============================================================================
-- Otel Rezervasyon ve Konaklama Yonetim Sistemi
-- 06_benchmark_indexes.sql - Indeksli vs Indekssiz Sorgu Suresi Karsilastirmasi
-- ============================================================================
-- Bu betigi pgAdmin Query Tool veya psql ile calistirip cikan
-- "Execution Time" degerlerini proje raporundaki tabloya kaydedebilirsiniz.
-- ============================================================================

-- Not: Kucuk tablolarda PostgreSQL Seq Scan secebilir; gercekci fark gormek icin
-- enable_seqscan kapatilarak veya buyuk veri olcegiyle olcum yapilabilir.
ANALYZE;

\echo '=== [1] INDEKSSIZ OLCUM (Indeksler gecici olarak kaldiriliyor) ==='
DROP INDEX IF EXISTS idx_rezervasyon_oda_tarih;
DROP INDEX IF EXISTS idx_rezervasyon_durum_tarih;
DROP INDEX IF EXISTS idx_oda_numarasi;
DROP INDEX IF EXISTS idx_kullanici_eposta;
DROP INDEX IF EXISTS idx_kullanici_eposta_lower;

-- 1A. Rezervasyon tarih araligi cakisma sorgusu (indekssiz)
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM Rezervasyon
WHERE oda_id = 5
  AND durum IN ('BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI')
  AND giris_tarihi < CURRENT_DATE + 10
  AND cikis_tarihi > CURRENT_DATE - 30;

-- 1B. Oda numarasina gore sorgu (indekssiz)
EXPLAIN (ANALYZE, BUFFERS)
SELECT o.*, ot.tip_adi
FROM Oda o
JOIN OdaTipi ot ON ot.oda_tipi_id = o.oda_tipi_id
WHERE o.oda_numarasi = '304';

-- 1C. Misafir e-postasina gore sorgu (indekssiz, buyuk/kucuk harf duyarsiz)
EXPLAIN (ANALYZE, BUFFERS)
SELECT k.kullanici_id, k.ad, k.soyad, m.telefon
FROM Kullanici k
JOIN Misafir m ON m.kullanici_id = k.kullanici_id
WHERE LOWER(k.e_posta) = 'misafir@otel.com';


\echo '=== [2] INDEKSLI OLCUM (Indeksler yeniden olusturuluyor) ==='
CREATE INDEX idx_rezervasyon_oda_tarih ON Rezervasyon (oda_id, giris_tarihi, cikis_tarihi);
CREATE INDEX idx_rezervasyon_durum_tarih ON Rezervasyon (durum, giris_tarihi, cikis_tarihi);
CREATE INDEX idx_oda_numarasi ON Oda (oda_numarasi);
CREATE INDEX idx_kullanici_eposta ON Kullanici (e_posta);
CREATE INDEX idx_kullanici_eposta_lower ON Kullanici (LOWER(e_posta));
ANALYZE;

-- 2A. Rezervasyon tarih araligi cakisma sorgusu (indeksli)
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM Rezervasyon
WHERE oda_id = 5
  AND durum IN ('BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI')
  AND giris_tarihi < CURRENT_DATE + 10
  AND cikis_tarihi > CURRENT_DATE - 30;

-- 2B. Oda numarasina gore sorgu (indeksli)
EXPLAIN (ANALYZE, BUFFERS)
SELECT o.*, ot.tip_adi
FROM Oda o
JOIN OdaTipi ot ON ot.oda_tipi_id = o.oda_tipi_id
WHERE o.oda_numarasi = '304';

-- 2C. Misafir e-postasina gore sorgu (indeksli)
EXPLAIN (ANALYZE, BUFFERS)
SELECT k.kullanici_id, k.ad, k.soyad, m.telefon
FROM Kullanici k
JOIN Misafir m ON m.kullanici_id = k.kullanici_id
WHERE LOWER(k.e_posta) = 'misafir@otel.com';
