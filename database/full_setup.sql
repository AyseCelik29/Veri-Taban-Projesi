-- ============================================================================
-- Otel Rezervasyon ve Konaklama Yonetim Sistemi
-- 01_schema.sql - PostgreSQL 18 (En az 3NF Normalize Edilmis Sema)
-- ============================================================================
-- Not: Veritabani olusturmak icin once pgAdmin veya psql ile:
--   CREATE DATABASE otel_rezervasyon_db WITH ENCODING 'UTF8';
-- ardindan bu betigi o veritabaninda calistirin.
-- ============================================================================

-- Temiz kurulum icin (tersten sirayla) mevcut tablolari kaldir
DROP TABLE IF EXISTS EpostaBildirim CASCADE;
DROP TABLE IF EXISTS IslemLog CASCADE;
DROP TABLE IF EXISTS TemizlikKaydi CASCADE;
DROP TABLE IF EXISTS Odeme CASCADE;
DROP TABLE IF EXISTS KonaklamaHizmeti CASCADE;
DROP TABLE IF EXISTS EkHizmet CASCADE;
DROP TABLE IF EXISTS Konaklama CASCADE;
DROP TABLE IF EXISTS Rezervasyon CASCADE;
DROP TABLE IF EXISTS Personel CASCADE;
DROP TABLE IF EXISTS Misafir CASCADE;
DROP TABLE IF EXISTS Kullanici CASCADE;
DROP TABLE IF EXISTS SezonFiyati CASCADE;
DROP TABLE IF EXISTS Oda CASCADE;
DROP TABLE IF EXISTS OdaTipi CASCADE;

-- 1. OdaTipi
CREATE TABLE OdaTipi (
    oda_tipi_id SERIAL PRIMARY KEY,
    tip_adi     VARCHAR(80) NOT NULL UNIQUE,
    kapasite    INT NOT NULL CHECK (kapasite BETWEEN 1 AND 10),
    aciklama    TEXT
);

-- 2. Oda
CREATE TABLE Oda (
    oda_id       SERIAL PRIMARY KEY,
    oda_numarasi VARCHAR(10) NOT NULL UNIQUE,
    oda_tipi_id  INT NOT NULL REFERENCES OdaTipi(oda_tipi_id) ON DELETE RESTRICT,
    kat          INT NOT NULL DEFAULT 1 CHECK (kat >= 0),
    durum        VARCHAR(20) NOT NULL DEFAULT 'BOS'
                 CHECK (durum IN ('BOS', 'DOLU', 'TEMIZLIKTE', 'BAKIMDA'))
);

-- 3. SezonFiyati
CREATE TABLE SezonFiyati (
    sezon_fiyati_id  SERIAL PRIMARY KEY,
    oda_tipi_id      INT NOT NULL REFERENCES OdaTipi(oda_tipi_id) ON DELETE CASCADE,
    sezon_adi        VARCHAR(60) NOT NULL DEFAULT 'Standart Sezon',
    baslangic_tarihi DATE NOT NULL,
    bitis_tarihi     DATE NOT NULL,
    fiyat            NUMERIC(12, 2) NOT NULL CHECK (fiyat > 0),
    CONSTRAINT chk_sezon_tarih CHECK (bitis_tarihi > baslangic_tarihi)
);

-- 4. Kullanici (JWT Kimlik Dogrulama ve RBAC)
CREATE TABLE Kullanici (
    kullanici_id     SERIAL PRIMARY KEY,
    ad               VARCHAR(60) NOT NULL,
    soyad            VARCHAR(60) NOT NULL,
    e_posta          VARCHAR(120) NOT NULL UNIQUE,
    sifre_hash       VARCHAR(255) NOT NULL,
    rol              VARCHAR(20) NOT NULL DEFAULT 'MISAFIR'
                     CHECK (rol IN ('MISAFIR', 'RESEPSIYON', 'YONETICI')),
    aktif            BOOLEAN NOT NULL DEFAULT TRUE,
    olusturma_tarihi TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 5. Misafir
CREATE TABLE Misafir (
    misafir_id   SERIAL PRIMARY KEY,
    kullanici_id INT NOT NULL UNIQUE REFERENCES Kullanici(kullanici_id) ON DELETE CASCADE,
    tc_kimlik    VARCHAR(11) UNIQUE,
    telefon      VARCHAR(25),
    adres        TEXT,
    dogum_tarihi DATE
);

-- 6. Personel
CREATE TABLE Personel (
    personel_id        SERIAL PRIMARY KEY,
    kullanici_id       INT NOT NULL UNIQUE REFERENCES Kullanici(kullanici_id) ON DELETE CASCADE,
    unvan              VARCHAR(60) NOT NULL,
    departman          VARCHAR(60) NOT NULL DEFAULT 'On Buro',
    maas               NUMERIC(12, 2) CHECK (maas IS NULL OR maas >= 0),
    ise_baslama_tarihi DATE NOT NULL DEFAULT CURRENT_DATE
);

-- 7. Rezervasyon
CREATE TABLE Rezervasyon (
    rezervasyon_id   SERIAL PRIMARY KEY,
    misafir_id       INT NOT NULL REFERENCES Misafir(misafir_id) ON DELETE RESTRICT,
    oda_id           INT NOT NULL REFERENCES Oda(oda_id) ON DELETE RESTRICT,
    giris_tarihi     DATE NOT NULL,
    cikis_tarihi     DATE NOT NULL,
    kisi_sayisi      INT NOT NULL DEFAULT 1 CHECK (kisi_sayisi >= 1),
    toplam_tutar     NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (toplam_tutar >= 0),
    durum            VARCHAR(20) NOT NULL DEFAULT 'BEKLEMEDE'
                     CHECK (durum IN ('BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI', 'TAMAMLANDI', 'IPTAL')),
    notlar           TEXT,
    olusturma_tarihi TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_rezervasyon_tarih CHECK (cikis_tarihi > giris_tarihi)
);

-- 8. Konaklama
CREATE TABLE Konaklama (
    konaklama_id        SERIAL PRIMARY KEY,
    rezervasyon_id      INT NOT NULL UNIQUE REFERENCES Rezervasyon(rezervasyon_id) ON DELETE RESTRICT,
    gercek_giris_tarihi TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    gercek_cikis_tarihi TIMESTAMP,
    toplam_tutar        NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (toplam_tutar >= 0),
    durum               VARCHAR(20) NOT NULL DEFAULT 'AKTIF'
                        CHECK (durum IN ('AKTIF', 'TAMAMLANDI')),
    CONSTRAINT chk_konaklama_cikis CHECK (gercek_cikis_tarihi IS NULL OR gercek_cikis_tarihi >= gercek_giris_tarihi)
);

-- 9. EkHizmet
CREATE TABLE EkHizmet (
    ek_hizmet_id SERIAL PRIMARY KEY,
    hizmet_adi   VARCHAR(80) NOT NULL UNIQUE,
    aciklama     TEXT,
    birim_fiyat  NUMERIC(12, 2) NOT NULL CHECK (birim_fiyat >= 0),
    aktif        BOOLEAN NOT NULL DEFAULT TRUE
);

-- 10. KonaklamaHizmeti (Konaklama - EkHizmet N:M ara tablosu)
CREATE TABLE KonaklamaHizmeti (
    konaklama_hizmeti_id SERIAL PRIMARY KEY,
    konaklama_id         INT NOT NULL REFERENCES Konaklama(konaklama_id) ON DELETE CASCADE,
    ek_hizmet_id         INT NOT NULL REFERENCES EkHizmet(ek_hizmet_id) ON DELETE RESTRICT,
    adet                 INT NOT NULL DEFAULT 1 CHECK (adet > 0),
    birim_fiyat          NUMERIC(12, 2) NOT NULL CHECK (birim_fiyat >= 0),
    islem_tarihi         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 11. Odeme
CREATE TABLE Odeme (
    odeme_id     SERIAL PRIMARY KEY,
    konaklama_id INT NOT NULL REFERENCES Konaklama(konaklama_id) ON DELETE RESTRICT,
    tutar        NUMERIC(12, 2) NOT NULL CHECK (tutar > 0),
    odeme_tarihi TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    odeme_tipi   VARCHAR(25) NOT NULL
                 CHECK (odeme_tipi IN ('NAKIT', 'KREDI_KARTI', 'HAVALE', 'ONLINE')),
    aciklama     TEXT
);

-- 12. TemizlikKaydi
CREATE TABLE TemizlikKaydi (
    temizlik_kaydi_id SERIAL PRIMARY KEY,
    oda_id            INT NOT NULL REFERENCES Oda(oda_id) ON DELETE CASCADE,
    personel_id       INT NOT NULL REFERENCES Personel(personel_id) ON DELETE RESTRICT,
    temizlik_tarihi   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    durum             VARCHAR(20) NOT NULL DEFAULT 'PLANLANDI'
                      CHECK (durum IN ('PLANLANDI', 'DEVAM_EDIYOR', 'TAMAMLANDI')),
    notlar            TEXT
);

-- 13. IslemLog (Trigger audit kayitlari)
CREATE TABLE IslemLog (
    log_id     SERIAL PRIMARY KEY,
    kayit_id   INT,
    tablo_adi  VARCHAR(50) NOT NULL,
    islem_tipi VARCHAR(20) NOT NULL,
    aciklama   TEXT NOT NULL,
    tarih      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 14. EpostaBildirim (Ek puan: e-posta bildirimi gecmisi ve denetim)
CREATE TABLE EpostaBildirim (
    bildirim_id   SERIAL PRIMARY KEY,
    alici_eposta  VARCHAR(120) NOT NULL,
    konu          VARCHAR(200) NOT NULL,
    icerik        TEXT NOT NULL,
    durum         VARCHAR(20) NOT NULL DEFAULT 'KAYDEDILDI'
                  CHECK (durum IN ('KAYDEDILDI', 'GONDERILDI', 'HATA')),
    gonderim_tarihi TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);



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



-- ============================================================================
-- Otel Rezervasyon ve Konaklama Yonetim Sistemi
-- 03_triggers.sql - Veritabani Seviyesinde Is Kurallari (TRIGGER)
-- ============================================================================
-- 1. trg_rezervasyon_cakisma_kontrol : Ayni odada cakisan rezervasyonu engelle
-- 2. trg_konaklama_oda_durumu        : Check-in'de DOLU / Check-out'ta TEMIZLIKTE
-- 3. trg_rezervasyon_log &           : Rezervasyon ve odeme degisikliklerini
--    trg_odeme_log                     IslemLog tablosuna yaz
-- 4. trg_temizlik_oda_musait (Ek)    : Temizlik TAMAMLANDI ise oda BOS olur
-- 5. trg_sezon_cakisma_kontrol (Ek)  : Ayni oda tipi icin cakisan sezon fiyatini onle
-- ============================================================================

-- TRIGGER 1: Ayni odada cakisan tarihli rezervasyonu engelleme
CREATE OR REPLACE FUNCTION fn_rezervasyon_cakisma_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.cikis_tarihi <= NEW.giris_tarihi THEN
        RAISE EXCEPTION 'Cikis tarihi (%) giris tarihinden (%) buyuk olmalidir.',
            NEW.cikis_tarihi, NEW.giris_tarihi
            USING ERRCODE = '22007';
    END IF;

    -- Yeni veya guncellenen rezervasyon IPTAL veya TAMAMLANDI degilse cakisma ara
    IF NEW.durum NOT IN ('IPTAL', 'TAMAMLANDI') THEN
        IF EXISTS (
            SELECT 1
            FROM Rezervasyon r
            WHERE r.oda_id = NEW.oda_id
              AND r.rezervasyon_id <> COALESCE(NEW.rezervasyon_id, -1)
              AND r.durum IN ('BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI')
              AND NEW.giris_tarihi < r.cikis_tarihi
              AND NEW.cikis_tarihi > r.giris_tarihi
        ) THEN
            RAISE EXCEPTION 'Secilen oda (%) icin % - % tarihleri arasinda cakisan aktif rezervasyon bulunmaktadir.',
                NEW.oda_id, NEW.giris_tarihi, NEW.cikis_tarihi
                USING ERRCODE = '23505';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_rezervasyon_cakisma_kontrol ON Rezervasyon;
CREATE TRIGGER trg_rezervasyon_cakisma_kontrol
BEFORE INSERT OR UPDATE ON Rezervasyon
FOR EACH ROW
EXECUTE FUNCTION fn_rezervasyon_cakisma_kontrol();


-- TRIGGER 2: Check-in'de oda "DOLU", check-out'ta "TEMIZLIKTE" yapma
CREATE OR REPLACE FUNCTION fn_konaklama_oda_durumu()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_oda_id INT;
BEGIN
    SELECT oda_id INTO v_oda_id
    FROM Rezervasyon
    WHERE rezervasyon_id = NEW.rezervasyon_id;

    -- Check-in: Yeni aktif konaklama acildiginda odayi DOLU yap
    IF TG_OP = 'INSERT' AND NEW.durum = 'AKTIF' AND NEW.gercek_cikis_tarihi IS NULL THEN
        UPDATE Oda
        SET durum = 'DOLU'
        WHERE oda_id = v_oda_id;

        UPDATE Rezervasyon
        SET durum = 'GIRIS_YAPILDI'
        WHERE rezervasyon_id = NEW.rezervasyon_id
          AND durum IN ('BEKLEMEDE', 'ONAYLANDI');

    -- Check-out: Konaklama kapatildiginda veya gercek cikis tarihi girildiginde odayi TEMIZLIKTE yap
    ELSIF TG_OP = 'UPDATE' AND (
        (NEW.durum = 'TAMAMLANDI' AND OLD.durum <> 'TAMAMLANDI')
        OR (NEW.gercek_cikis_tarihi IS NOT NULL AND OLD.gercek_cikis_tarihi IS NULL)
    ) THEN
        UPDATE Oda
        SET durum = 'TEMIZLIKTE'
        WHERE oda_id = v_oda_id;

        UPDATE Rezervasyon
        SET durum = 'TAMAMLANDI'
        WHERE rezervasyon_id = NEW.rezervasyon_id
          AND durum <> 'TAMAMLANDI';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_konaklama_oda_durumu ON Konaklama;
CREATE TRIGGER trg_konaklama_oda_durumu
AFTER INSERT OR UPDATE ON Konaklama
FOR EACH ROW
EXECUTE FUNCTION fn_konaklama_oda_durumu();


-- TRIGGER 3: Rezervasyon ve odeme degisikliklerini IslemLog'a yazma
CREATE OR REPLACE FUNCTION fn_islem_log_kaydet()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kayit_id INT;
    v_aciklama TEXT;
BEGIN
    IF TG_TABLE_NAME = 'rezervasyon' THEN
        v_kayit_id := COALESCE(NEW.rezervasyon_id, OLD.rezervasyon_id);

        IF TG_OP = 'INSERT' THEN
            v_aciklama := format('Yeni rezervasyon olusturuldu. Oda ID: %s, Misafir ID: %s, Tarih: %s -> %s, Durum: %s, Tutar: %s TL',
                NEW.oda_id, NEW.misafir_id, NEW.giris_tarihi, NEW.cikis_tarihi, NEW.durum, NEW.toplam_tutar);
        ELSIF TG_OP = 'UPDATE' THEN
            v_aciklama := format('Rezervasyon guncellendi. Durum: %s -> %s, Tarih: %s/%s -> %s/%s, Tutar: %s -> %s TL',
                OLD.durum, NEW.durum, OLD.giris_tarihi, OLD.cikis_tarihi, NEW.giris_tarihi, NEW.cikis_tarihi, OLD.toplam_tutar, NEW.toplam_tutar);
        ELSIF TG_OP = 'DELETE' THEN
            v_aciklama := format('Rezervasyon silindi. Oda ID: %s, Misafir ID: %s, Tarih: %s -> %s',
                OLD.oda_id, OLD.misafir_id, OLD.giris_tarihi, OLD.cikis_tarihi);
        END IF;

    ELSIF TG_TABLE_NAME = 'odeme' THEN
        v_kayit_id := COALESCE(NEW.odeme_id, OLD.odeme_id);

        IF TG_OP = 'INSERT' THEN
            v_aciklama := format('Yeni odeme alindi. Konaklama ID: %s, Tutar: %s TL, Tip: %s',
                NEW.konaklama_id, NEW.tutar, NEW.odeme_tipi);
        ELSIF TG_OP = 'UPDATE' THEN
            v_aciklama := format('Odeme guncellendi. Tutar: %s -> %s TL, Tip: %s -> %s',
                OLD.tutar, NEW.tutar, OLD.odeme_tipi, NEW.odeme_tipi);
        ELSIF TG_OP = 'DELETE' THEN
            v_aciklama := format('Odeme silindi. Konaklama ID: %s, Tutar: %s TL',
                OLD.konaklama_id, OLD.tutar);
        END IF;
    END IF;

    INSERT INTO IslemLog (kayit_id, tablo_adi, islem_tipi, aciklama, tarih)
    VALUES (
        v_kayit_id,
        UPPER(TG_TABLE_NAME),
        TG_OP,
        v_aciklama,
        CURRENT_TIMESTAMP
    );

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_rezervasyon_log ON Rezervasyon;
CREATE TRIGGER trg_rezervasyon_log
AFTER INSERT OR UPDATE OR DELETE ON Rezervasyon
FOR EACH ROW
EXECUTE FUNCTION fn_islem_log_kaydet();

DROP TRIGGER IF EXISTS trg_odeme_log ON Odeme;
CREATE TRIGGER trg_odeme_log
AFTER INSERT OR UPDATE OR DELETE ON Odeme
FOR EACH ROW
EXECUTE FUNCTION fn_islem_log_kaydet();


-- TRIGGER 4 (EK): Temizlik tamamlandiginda TEMIZLIKTE olan odayi BOS yap
CREATE OR REPLACE FUNCTION fn_temizlik_oda_durumu()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.durum = 'TAMAMLANDI' THEN
        UPDATE Oda
        SET durum = 'BOS'
        WHERE oda_id = NEW.oda_id
          AND durum = 'TEMIZLIKTE';
    ELSIF NEW.durum = 'DEVAM_EDIYOR' THEN
        UPDATE Oda
        SET durum = 'TEMIZLIKTE'
        WHERE oda_id = NEW.oda_id
          AND durum = 'BOS';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_temizlik_oda_durumu ON TemizlikKaydi;
CREATE TRIGGER trg_temizlik_oda_durumu
AFTER INSERT OR UPDATE ON TemizlikKaydi
FOR EACH ROW
EXECUTE FUNCTION fn_temizlik_oda_durumu();


-- TRIGGER 5 (EK): Ayni oda tipi icin cakisan sezon fiyat araligini engelle
CREATE OR REPLACE FUNCTION fn_sezon_cakisma_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM SezonFiyati sf
        WHERE sf.oda_tipi_id = NEW.oda_tipi_id
          AND sf.sezon_fiyati_id <> COALESCE(NEW.sezon_fiyati_id, -1)
          AND NEW.baslangic_tarihi < sf.bitis_tarihi
          AND NEW.bitis_tarihi > sf.baslangic_tarihi
    ) THEN
        RAISE EXCEPTION 'Bu oda tipi (%) icin % - % tarih araliginda tanimli baska bir sezon fiyati bulunmaktadir.',
            NEW.oda_tipi_id, NEW.baslangic_tarihi, NEW.bitis_tarihi
            USING ERRCODE = '23505';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sezon_cakisma_kontrol ON SezonFiyati;
CREATE TRIGGER trg_sezon_cakisma_kontrol
BEFORE INSERT OR UPDATE ON SezonFiyati
FOR EACH ROW
EXECUTE FUNCTION fn_sezon_cakisma_kontrol();



-- ============================================================================
-- Otel Rezervasyon ve Konaklama Yonetim Sistemi
-- 04_procedures_views.sql - STORED PROCEDURE ve VIEW Tanimlari
-- ============================================================================

-- ============================================================================
-- SP 1: Tarih araligi + oda tipine gore bos odalari getirme
-- (p_oda_tipi_id NULL verilirse tum oda tipleri listelenir)
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_musait_odalari_getir(
    p_giris_tarihi DATE,
    p_cikis_tarihi DATE,
    p_oda_tipi_id  INT,
    INOUT p_cursor REFCURSOR
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_cikis_tarihi <= p_giris_tarihi THEN
        RAISE EXCEPTION 'Cikis tarihi (%) giris tarihinden (%) buyuk olmalidir.',
            p_cikis_tarihi, p_giris_tarihi;
    END IF;

    OPEN p_cursor FOR
        SELECT
            o.oda_id,
            o.oda_numarasi,
            o.kat,
            ot.oda_tipi_id,
            ot.tip_adi,
            ot.kapasite,
            ot.aciklama,
            o.durum AS guncel_oda_durumu,
            (p_cikis_tarihi - p_giris_tarihi) AS gece_sayisi,
            COALESCE((
                SELECT SUM(sf.fiyat)
                FROM generate_series(p_giris_tarihi, p_cikis_tarihi - INTERVAL '1 day', INTERVAL '1 day') AS gun(tarih)
                LEFT JOIN SezonFiyati sf
                    ON sf.oda_tipi_id = o.oda_tipi_id
                   AND gun.tarih::DATE >= sf.baslangic_tarihi
                   AND gun.tarih::DATE < sf.bitis_tarihi
            ), 0.00)::NUMERIC(12, 2) AS donem_toplam_oda_tutari
        FROM Oda o
        INNER JOIN OdaTipi ot ON ot.oda_tipi_id = o.oda_tipi_id
        WHERE (p_oda_tipi_id IS NULL OR o.oda_tipi_id = p_oda_tipi_id)
          AND o.durum <> 'BAKIMDA'
          AND NOT EXISTS (
              SELECT 1
              FROM Rezervasyon r
              WHERE r.oda_id = o.oda_id
                AND r.durum IN ('BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI')
                AND p_giris_tarihi < r.cikis_tarihi
                AND p_cikis_tarihi > r.giris_tarihi
          )
        ORDER BY ot.oda_tipi_id, o.oda_numarasi;
END;
$$;


-- ============================================================================
-- SP 2: Konaklama toplam tutarini hesaplama
-- (Her gecenin sezon fiyatlari toplami + ek hizmetler)
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_konaklama_toplam_tutar_hesapla(
    p_konaklama_id INT,
    INOUT p_toplam_tutar NUMERIC(12, 2) DEFAULT 0.00
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_oda_tipi_id      INT;
    v_giris_tarihi     DATE;
    v_cikis_tarihi     DATE;
    v_oda_tutari       NUMERIC(12, 2) := 0.00;
    v_ek_hizmet_tutari NUMERIC(12, 2) := 0.00;
BEGIN
    SELECT
        o.oda_tipi_id,
        r.giris_tarihi,
        r.cikis_tarihi
    INTO
        v_oda_tipi_id,
        v_giris_tarihi,
        v_cikis_tarihi
    FROM Konaklama k
    INNER JOIN Rezervasyon r ON r.rezervasyon_id = k.rezervasyon_id
    INNER JOIN Oda o ON o.oda_id = r.oda_id
    WHERE k.konaklama_id = p_konaklama_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Konaklama ID (%) bulunamadi.', p_konaklama_id;
    END IF;

    -- Her gece [giris_tarihi, cikis_tarihi) icin ilgili sezon fiyatini topla
    SELECT COALESCE(SUM(sf.fiyat), 0.00)
    INTO v_oda_tutari
    FROM generate_series(v_giris_tarihi, v_cikis_tarihi - INTERVAL '1 day', INTERVAL '1 day') AS gece(tarih)
    LEFT JOIN SezonFiyati sf
        ON sf.oda_tipi_id = v_oda_tipi_id
       AND gece.tarih::DATE >= sf.baslangic_tarihi
       AND gece.tarih::DATE < sf.bitis_tarihi;

    -- Konaklamaya bagli ek hizmetlerin toplamini hesapla
    SELECT COALESCE(SUM(kh.adet * kh.birim_fiyat), 0.00)
    INTO v_ek_hizmet_tutari
    FROM KonaklamaHizmeti kh
    WHERE kh.konaklama_id = p_konaklama_id;

    p_toplam_tutar := ROUND(v_oda_tutari + v_ek_hizmet_tutari, 2);

    UPDATE Konaklama
    SET toplam_tutar = p_toplam_tutar
    WHERE konaklama_id = p_konaklama_id;
END;
$$;


-- ============================================================================
-- SP 3: Aylik doluluk orani ve gelir raporu
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_aylik_doluluk_gelir_raporu(
    p_yil INT,
    p_ay  INT,
    INOUT p_cursor REFCURSOR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ay_basi    DATE;
    v_ay_sonu    DATE;
    v_gun_sayisi INT;
    v_toplam_oda INT;
BEGIN
    IF p_ay < 1 OR p_ay > 12 THEN
        RAISE EXCEPTION 'Gecersiz ay degeri: %. Ay 1 ile 12 arasinda olmalidir.', p_ay;
    END IF;

    v_ay_basi := make_date(p_yil, p_ay, 1);
    v_ay_sonu := (v_ay_basi + INTERVAL '1 month')::DATE;
    v_gun_sayisi := (v_ay_sonu - v_ay_basi);

    SELECT COUNT(*) INTO v_toplam_oda FROM Oda;

    OPEN p_cursor FOR
        WITH ay_gunleri AS (
            SELECT generate_series(v_ay_basi, v_ay_sonu - INTERVAL '1 day', INTERVAL '1 day')::DATE AS gun
        ),
        dolu_oda_geceleri AS (
            SELECT
                g.gun,
                COUNT(DISTINCT r.oda_id) AS dolu_oda_sayisi
            FROM ay_gunleri g
            LEFT JOIN Rezervasyon r
                ON r.durum IN ('ONAYLANDI', 'GIRIS_YAPILDI', 'TAMAMLANDI')
               AND g.gun >= r.giris_tarihi
               AND g.gun < r.cikis_tarihi
            GROUP BY g.gun
        ),
        doluluk_ozet AS (
            SELECT
                COALESCE(SUM(dolu_oda_sayisi), 0) AS toplam_dolu_oda_gecesi,
                (v_toplam_oda * v_gun_sayisi) AS toplam_kapasite_oda_gecesi
            FROM dolu_oda_geceleri
        ),
        gelir_ozet AS (
            SELECT
                COALESCE(SUM(od.tutar), 0.00) AS toplam_tahsilat_geliri,
                COUNT(od.odeme_id) AS odeme_adedi
            FROM Odeme od
            WHERE od.odeme_tarihi >= v_ay_basi::TIMESTAMP
              AND od.odeme_tarihi < v_ay_sonu::TIMESTAMP
        ),
        rez_ozet AS (
            SELECT
                COUNT(*) AS rezervasyon_sayisi,
                COUNT(*) FILTER (WHERE r.durum = 'IPTAL') AS iptal_sayisi
            FROM Rezervasyon r
            WHERE r.giris_tarihi >= v_ay_basi
              AND r.giris_tarihi < v_ay_sonu
        )
        SELECT
            p_yil AS yil,
            p_ay AS ay,
            v_toplam_oda AS toplam_oda_sayisi,
            v_gun_sayisi AS aydaki_gun_sayisi,
            doz.toplam_dolu_oda_gecesi,
            doz.toplam_kapasite_oda_gecesi,
            CASE
                WHEN doz.toplam_kapasite_oda_gecesi = 0 THEN 0.00
                ELSE ROUND((doz.toplam_dolu_oda_gecesi::NUMERIC / doz.toplam_kapasite_oda_gecesi) * 100, 2)
            END AS doluluk_orani_yuzde,
            goz.toplam_tahsilat_geliri,
            goz.odeme_adedi,
            roz.rezervasyon_sayisi,
            roz.iptal_sayisi
        FROM doluluk_ozet doz
        CROSS JOIN gelir_ozet goz
        CROSS JOIN rez_ozet roz;
END;
$$;


-- ============================================================================
-- SP 4 (Yardimci): Oda + tarih araligi icin sezon fiyati toplamini hesapla
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_rezervasyon_fiyat_hesapla(
    p_oda_id       INT,
    p_giris_tarihi DATE,
    p_cikis_tarihi DATE,
    INOUT p_toplam_tutar NUMERIC(12, 2) DEFAULT 0.00
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_oda_tipi_id INT;
BEGIN
    IF p_cikis_tarihi <= p_giris_tarihi THEN
        RAISE EXCEPTION 'Cikis tarihi (%) giris tarihinden (%) buyuk olmalidir.',
            p_cikis_tarihi, p_giris_tarihi;
    END IF;

    SELECT oda_tipi_id INTO v_oda_tipi_id
    FROM Oda
    WHERE oda_id = p_oda_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Oda ID (%) bulunamadi.', p_oda_id;
    END IF;

    SELECT COALESCE(SUM(sf.fiyat), 0.00)
    INTO p_toplam_tutar
    FROM generate_series(p_giris_tarihi, p_cikis_tarihi - INTERVAL '1 day', INTERVAL '1 day') AS gece(tarih)
    LEFT JOIN SezonFiyati sf
        ON sf.oda_tipi_id = v_oda_tipi_id
       AND gece.tarih::DATE >= sf.baslangic_tarihi
       AND gece.tarih::DATE < sf.bitis_tarihi;

    p_toplam_tutar := ROUND(p_toplam_tutar, 2);
END;
$$;


-- ============================================================================
-- VIEW 1: Bugun giris ve cikis yapacak misafirler (ayrica aktif konaklayanlar)
-- ============================================================================
CREATE OR REPLACE VIEW vw_bugun_giris_cikis_misafirler AS
SELECT
    r.rezervasyon_id,
    k.konaklama_id,
    o.oda_id,
    o.oda_numarasi,
    ot.tip_adi AS oda_tipi,
    m.misafir_id,
    ku.ad || ' ' || ku.soyad AS misafir_ad_soyad,
    ku.e_posta AS misafir_eposta,
    m.telefon AS misafir_telefon,
    r.giris_tarihi,
    r.cikis_tarihi,
    r.durum AS rezervasyon_durumu,
    k.durum AS konaklama_durumu,
    r.toplam_tutar AS rezervasyon_tutari,
    COALESCE(k.toplam_tutar, r.toplam_tutar) AS guncel_tutar,
    CASE
        WHEN r.giris_tarihi = CURRENT_DATE AND r.durum IN ('BEKLEMEDE', 'ONAYLANDI') THEN 'BUGUN_GIRIS'
        WHEN r.cikis_tarihi = CURRENT_DATE AND r.durum = 'GIRIS_YAPILDI' THEN 'BUGUN_CIKIS'
        WHEN r.cikis_tarihi = CURRENT_DATE AND r.durum = 'TAMAMLANDI' THEN 'CIKIS_YAPTI'
        WHEN r.giris_tarihi = CURRENT_DATE AND r.durum = 'GIRIS_YAPILDI' THEN 'GIRIS_YAPTI'
        WHEN k.durum = 'AKTIF' THEN 'KONAKLIYOR'
        ELSE 'DIGER'
    END AS hareket_tipi
FROM Rezervasyon r
INNER JOIN Oda o ON o.oda_id = r.oda_id
INNER JOIN OdaTipi ot ON ot.oda_tipi_id = o.oda_tipi_id
INNER JOIN Misafir m ON m.misafir_id = r.misafir_id
INNER JOIN Kullanici ku ON ku.kullanici_id = m.kullanici_id
LEFT JOIN Konaklama k ON k.rezervasyon_id = r.rezervasyon_id
WHERE r.durum <> 'IPTAL'
  AND (
      r.giris_tarihi = CURRENT_DATE
      OR r.cikis_tarihi = CURRENT_DATE
      OR k.durum = 'AKTIF'
  )
ORDER BY hareket_tipi, o.oda_numarasi;


-- ============================================================================
-- VIEW 2: Oda bazinda guncel durum + son temizlik tarihi ve personel bilgisi
-- ============================================================================
CREATE OR REPLACE VIEW vw_oda_durum_son_temizlik AS
SELECT
    o.oda_id,
    o.oda_numarasi,
    o.kat,
    o.durum AS guncel_durum,
    ot.oda_tipi_id,
    ot.tip_adi AS oda_tipi,
    ot.kapasite,
    son_t.temizlik_kaydi_id,
    son_t.temizlik_tarihi AS son_temizlik_tarihi,
    son_t.durum AS son_temizlik_durumu,
    son_t.personel_ad_soyad AS son_temizleyen_personel,
    aktif_r.aktif_misafir_ad_soyad,
    aktif_r.aktif_cikis_tarihi
FROM Oda o
INNER JOIN OdaTipi ot ON ot.oda_tipi_id = o.oda_tipi_id
LEFT JOIN LATERAL (
    SELECT
        tk.temizlik_kaydi_id,
        tk.temizlik_tarihi,
        tk.durum,
        pku.ad || ' ' || pku.soyad AS personel_ad_soyad
    FROM TemizlikKaydi tk
    INNER JOIN Personel p ON p.personel_id = tk.personel_id
    INNER JOIN Kullanici pku ON pku.kullanici_id = p.kullanici_id
    WHERE tk.oda_id = o.oda_id
    ORDER BY tk.temizlik_tarihi DESC, tk.temizlik_kaydi_id DESC
    LIMIT 1
) son_t ON TRUE
LEFT JOIN LATERAL (
    SELECT
        mku.ad || ' ' || mku.soyad AS aktif_misafir_ad_soyad,
        r.cikis_tarihi AS aktif_cikis_tarihi
    FROM Rezervasyon r
    INNER JOIN Konaklama k ON k.rezervasyon_id = r.rezervasyon_id
    INNER JOIN Misafir m ON m.misafir_id = r.misafir_id
    INNER JOIN Kullanici mku ON mku.kullanici_id = m.kullanici_id
    WHERE r.oda_id = o.oda_id
      AND k.durum = 'AKTIF'
    ORDER BY k.gercek_giris_tarihi DESC
    LIMIT 1
) aktif_r ON TRUE
ORDER BY o.oda_numarasi;


-- ============================================================================
-- VIEW 3 (EK): Oda tipine gore toplam rezervasyon ve gelir ozeti
-- ============================================================================
CREATE OR REPLACE VIEW vw_oda_tipi_gelir_ozeti AS
SELECT
    ot.oda_tipi_id,
    ot.tip_adi,
    COUNT(DISTINCT o.oda_id) AS oda_sayisi,
    COUNT(DISTINCT r.rezervasyon_id) FILTER (WHERE r.durum <> 'IPTAL') AS toplam_rezervasyon,
    COALESCE(SUM(od.tutar), 0.00)::NUMERIC(12, 2) AS toplam_gelir
FROM OdaTipi ot
LEFT JOIN Oda o ON o.oda_tipi_id = ot.oda_tipi_id
LEFT JOIN Rezervasyon r ON r.oda_id = o.oda_id
LEFT JOIN Konaklama k ON k.rezervasyon_id = r.rezervasyon_id
LEFT JOIN Odeme od ON od.konaklama_id = k.konaklama_id
GROUP BY ot.oda_tipi_id, ot.tip_adi
ORDER BY toplam_gelir DESC;



-- ============================================================================
-- Otel Rezervasyon ve Konaklama Yonetim Sistemi
-- 05_seed_data.sql - Ornek Veriler
-- ============================================================================
-- En az: 20 oda, 50 misafir, 200 rezervasyon
-- Uretilen: 5 oda tipi, 24 oda, 55 misafir, 6 personel, 8 ek hizmet,
--           3 yillik kesintisiz sezon fiyati, 220+ cakismasiz rezervasyon,
--           konaklama, ek hizmet, odeme ve temizlik kayitlari.
--
-- Demo Giris Hesaplari (Spring Boot baslangicinda BCrypt("123456") olarak hashlenir):
--   Yonetici   : yonetici@otel.com   / 123456
--   Resepsiyon : resepsiyon@otel.com / 123456
--   Misafir    : misafir@otel.com    / 123456
-- ============================================================================

-- 1. OdaTipi (5 tip)
INSERT INTO OdaTipi (tip_adi, kapasite, aciklama) VALUES
('Standart Tek Kisilik', 1, 'Sehir manzarali, konforlu tek kisilik yatak, calisma masasi, ucretsiz Wi-Fi.'),
('Standart Cift Kisilik', 2, 'Genis cift kisilik yatak, balkon, klima, minibar ve akilli TV.'),
('Deluxe', 2, 'Deniz manzarali ust kat odasi, jakuzili banyo, oturma alani ve espresso makinesi.'),
('Aile Odasi', 4, 'Bir cift kisilik ve iki tek kisilik yatak, genis banyo ve cocuk dostu donanim.'),
('Kral Dairesi', 4, 'Panoramik terasli luks suit, ozel salon, yemek alani ve VIP oda servisi.');

-- 2. Oda (24 oda - 4 kat x 6 oda)
INSERT INTO Oda (oda_numarasi, oda_tipi_id, kat, durum) VALUES
('101', 1, 1, 'BOS'),
('102', 1, 1, 'BOS'),
('103', 1, 1, 'BOS'),
('104', 2, 1, 'BOS'),
('105', 2, 1, 'BOS'),
('106', 2, 1, 'BOS'),
('201', 2, 2, 'BOS'),
('202', 2, 2, 'BOS'),
('203', 2, 2, 'BOS'),
('204', 3, 2, 'BOS'),
('205', 3, 2, 'BOS'),
('206', 3, 2, 'BOS'),
('301', 3, 3, 'BOS'),
('302', 3, 3, 'BOS'),
('303', 4, 3, 'BOS'),
('304', 4, 3, 'BOS'),
('305', 4, 3, 'BOS'),
('306', 4, 3, 'BAKIMDA'),
('401', 4, 4, 'BOS'),
('402', 4, 4, 'BOS'),
('403', 5, 4, 'BOS'),
('404', 5, 4, 'BOS'),
('405', 5, 4, 'BOS'),
('406', 5, 4, 'BOS');

-- 3. SezonFiyati (2025, 2026 ve 2027 yillari icin kesintisiz [baslangic, bitis) araliklari)
DO $$
DECLARE
    v_yil INT;
    v_tip RECORD;
    v_baz NUMERIC(12,2);
BEGIN
    FOR v_yil IN 2025..2027 LOOP
        FOR v_tip IN SELECT oda_tipi_id FROM OdaTipi ORDER BY oda_tipi_id LOOP
            v_baz := CASE v_tip.oda_tipi_id
                WHEN 1 THEN 1400.00
                WHEN 2 THEN 2200.00
                WHEN 3 THEN 3600.00
                WHEN 4 THEN 4800.00
                WHEN 5 THEN 9500.00
            END;

            -- Kis (Dusuk Sezon): 1 Ocak - 1 Nisan
            INSERT INTO SezonFiyati (oda_tipi_id, sezon_adi, baslangic_tarihi, bitis_tarihi, fiyat)
            VALUES (v_tip.oda_tipi_id, 'Kis Sezonu (Dusuk)', make_date(v_yil, 1, 1), make_date(v_yil, 4, 1), ROUND(v_baz * 0.85, 2));

            -- Ilkbahar (Orta Sezon): 1 Nisan - 1 Haziran
            INSERT INTO SezonFiyati (oda_tipi_id, sezon_adi, baslangic_tarihi, bitis_tarihi, fiyat)
            VALUES (v_tip.oda_tipi_id, 'Ilkbahar Sezonu (Orta)', make_date(v_yil, 4, 1), make_date(v_yil, 6, 1), ROUND(v_baz * 1.10, 2));

            -- Yaz (Yuksek Sezon): 1 Haziran - 1 Ekim
            INSERT INTO SezonFiyati (oda_tipi_id, sezon_adi, baslangic_tarihi, bitis_tarihi, fiyat)
            VALUES (v_tip.oda_tipi_id, 'Yaz Sezonu (Yuksek)', make_date(v_yil, 6, 1), make_date(v_yil, 10, 1), ROUND(v_baz * 1.55, 2));

            -- Sonbahar (Orta Sezon): 1 Ekim - 1 Aralik
            INSERT INTO SezonFiyati (oda_tipi_id, sezon_adi, baslangic_tarihi, bitis_tarihi, fiyat)
            VALUES (v_tip.oda_tipi_id, 'Sonbahar Sezonu (Orta)', make_date(v_yil, 10, 1), make_date(v_yil, 12, 1), ROUND(v_baz * 1.05, 2));

            -- Aralik (Kis / Yilbasi): 1 Aralik - sonraki yil 1 Ocak
            INSERT INTO SezonFiyati (oda_tipi_id, sezon_adi, baslangic_tarihi, bitis_tarihi, fiyat)
            VALUES (v_tip.oda_tipi_id, 'Aralik / Yilbasi Sezonu', make_date(v_yil, 12, 1), make_date(v_yil + 1, 1, 1), ROUND(v_baz * 1.25, 2));
        END LOOP;
    END LOOP;
END;
$$;

-- 4. EkHizmet (8 hizmet)
INSERT INTO EkHizmet (hizmet_adi, aciklama, birim_fiyat, aktif) VALUES
('Acik Bufe Kahvalti', 'Zengin yerel ve uluslararasi acik bufe kahvalti (kisi basi).', 350.00, TRUE),
('Havaalani Transferi', 'Ozel arac ile tek yon havaalani karsilama ve transfer.', 1200.00, TRUE),
('Spa & Masaj Paketi', '60 dakika klasik masaj, sauna ve hamam kullanimi.', 1500.00, TRUE),
('Minibar Paketi', 'Alkolsuz icecekler, atistirmaliklar ve ozel kahve cesitleri.', 450.00, TRUE),
('Oda Servisi Menu', '24 saat sicak yemek ve tatli oda servisi paketi.', 650.00, TRUE),
('Gec Check-out', 'Saat 16:00''ya kadar odayi kullanma ayricaligi.', 900.00, TRUE),
('Kuru Temizleme', 'Takim elbise veya gomlek icin ayni gun kuru temizleme.', 300.00, TRUE),
('Vale & Kapali Otopark', 'Gunluk kapali otopark ve vale hizmeti.', 200.00, TRUE);

-- 5. Kullanici + Personel (6 personel - DEMO_HASH Spring Boot tarafindan BCrypt("123456") yapilir)
DO $$
DECLARE
    v_uid INT;
BEGIN
    -- Yonetici (demo hesabi)
    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Ayse', 'Celik', 'yonetici@otel.com', 'BCRYPT_DEMO_123456', 'YONETICI')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Personel (kullanici_id, unvan, departman, maas, ise_baslama_tarihi)
    VALUES (v_uid, 'Genel Mudur', 'Yonetim', 65000.00, '2022-03-01');

    -- Resepsiyon (demo hesabi)
    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Elif Sudem', 'Kurt', 'resepsiyon@otel.com', 'BCRYPT_DEMO_123456', 'RESEPSIYON')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Personel (kullanici_id, unvan, departman, maas, ise_baslama_tarihi)
    VALUES (v_uid, 'Kidemli Resepsiyonist', 'On Buro', 38000.00, '2023-06-15');

    -- Diger Personeller
    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Mehmet', 'Yilmaz', 'mehmet.yilmaz@otel.com', 'BCRYPT_DEMO_123456', 'RESEPSIYON')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Personel (kullanici_id, unvan, departman, maas, ise_baslama_tarihi)
    VALUES (v_uid, 'Gece Muduru', 'On Buro', 42000.00, '2022-11-01');

    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Fatma', 'Demir', 'fatma.demir@otel.com', 'BCRYPT_DEMO_123456', 'RESEPSIYON')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Personel (kullanici_id, unvan, departman, maas, ise_baslama_tarihi)
    VALUES (v_uid, 'Kat Hizmetleri Sefi', 'Temizlik', 34000.00, '2021-09-10');

    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Hasan', 'Kaya', 'hasan.kaya@otel.com', 'BCRYPT_DEMO_123456', 'RESEPSIYON')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Personel (kullanici_id, unvan, departman, maas, ise_baslama_tarihi)
    VALUES (v_uid, 'Kat Gorevlisi', 'Temizlik', 29000.00, '2024-02-01');

    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Zeynep', 'Sahin', 'zeynep.sahin@otel.com', 'BCRYPT_DEMO_123456', 'RESEPSIYON')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Personel (kullanici_id, unvan, departman, maas, ise_baslama_tarihi)
    VALUES (v_uid, 'Kat Gorevlisi', 'Temizlik', 29000.00, '2024-04-20');
END;
$$;

-- 6. Kullanici + Misafir (55 misafir - ilk hesap demo: misafir@otel.com / 123456)
DO $$
DECLARE
    v_adlar TEXT[] := ARRAY[
        'Ahmet','Can','Deniz','Emre','Furkan','Gokhan','Halil','Ibrahim','Kaan','Kerem',
        'Mert','Murat','Oguz','Omer','Serkan','Sinan','Tolga','Ugur','Volkan','Yusuf',
        'Asli','Buse','Ceren','Derya','Ece','Esra','Gamze','Gizem','Irem','Leyla',
        'Melis','Merve','Nehir','Ozge','Pinar','Rabia','Selin','Seda','Tuba','Yasemin'
    ];
    v_soyadlar TEXT[] := ARRAY[
        'Yildiz','Aydin','Ozkan','Arslan','Dogan','Kilic','Aslan','Cetin','Kara','Koc',
        'Kurt','Ozdemir','Simsek','Tekin','Polat','Erdoğan','Aksoy','Gunes','Bulut','Sen'
    ];
    v_sehirler TEXT[] := ARRAY[
        'Istanbul','Ankara','Izmir','Antalya','Bursa','Trabzon','Eskisehir','Adana','Konya','Mugla'
    ];
    v_uid INT;
    v_ad TEXT;
    v_soyad TEXT;
    v_eposta TEXT;
    i INT;
BEGIN
    -- Demo misafir
    INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
    VALUES ('Deniz', 'Arslan', 'misafir@otel.com', 'BCRYPT_DEMO_123456', 'MISAFIR')
    RETURNING kullanici_id INTO v_uid;
    INSERT INTO Misafir (kullanici_id, tc_kimlik, telefon, adres, dogum_tarihi)
    VALUES (v_uid, '10000000001', '0532 100 00 01', 'Kadikoy, Istanbul', '1998-05-14');

    -- Diger 54 misafir
    FOR i IN 2..55 LOOP
        v_ad := v_adlar[((i * 7) % array_length(v_adlar, 1)) + 1];
        v_soyad := v_soyadlar[((i * 5) % array_length(v_soyadlar, 1)) + 1];
        v_eposta := lower(v_ad) || '.' || lower(v_soyad) || i || '@ornekmail.com';
        -- Turkce karakter sadeleştirme
        v_eposta := replace(v_eposta, 'ğ', 'g');

        INSERT INTO Kullanici (ad, soyad, e_posta, sifre_hash, rol)
        VALUES (v_ad, v_soyad, v_eposta, 'BCRYPT_DEMO_123456', 'MISAFIR')
        RETURNING kullanici_id INTO v_uid;

        INSERT INTO Misafir (kullanici_id, tc_kimlik, telefon, adres, dogum_tarihi)
        VALUES (
            v_uid,
            lpad((10000000000 + i * 17)::TEXT, 11, '0'),
            '053' || (i % 9) || ' ' || lpad((100 + i)::TEXT, 3, '0') || ' ' || lpad(((i * 13) % 90 + 10)::TEXT, 2, '0') || ' ' || lpad(((i * 29) % 90 + 10)::TEXT, 2, '0'),
            v_sehirler[(i % array_length(v_sehirler, 1)) + 1] || ', Turkiye',
            DATE '1970-01-01' + ((i * 273) % 12000)
        );
    END LOOP;
END;
$$;

-- 7. TemizlikKaydi (Her oda icin gecmis temizlik kayitlari)
DO $$
DECLARE
    v_oda RECORD;
    v_personel_ids INT[];
    v_pid INT;
BEGIN
    SELECT ARRAY_AGG(personel_id ORDER BY personel_id) INTO v_personel_ids
    FROM Personel
    WHERE departman = 'Temizlik';

    FOR v_oda IN SELECT oda_id FROM Oda ORDER BY oda_id LOOP
        v_pid := v_personel_ids[(v_oda.oda_id % array_length(v_personel_ids, 1)) + 1];
        INSERT INTO TemizlikKaydi (oda_id, personel_id, temizlik_tarihi, durum, notlar)
        VALUES (
            v_oda.oda_id,
            v_pid,
            CURRENT_TIMESTAMP - ((v_oda.oda_id % 5) + 1) * INTERVAL '1 day',
            'TAMAMLANDI',
            'Standart oda temizligi ve dezenfeksiyon tamamlandi.'
        );
    END LOOP;
END;
$$;

-- 8. 220+ Cakismasiz Rezervasyon, Konaklama, KonaklamaHizmeti ve Odeme
--    (trg_rezervasyon_cakisma_kontrol aktif iken eklenir!)
DO $$
DECLARE
    v_oda_ids INT[];
    v_misafir_ids INT[];
    v_hizmet_ids INT[];
    v_hizmet_fiyat NUMERIC(12,2);
    v_oda_id INT;
    v_oda_tipi_id INT;
    v_misafir_id INT;
    v_rez_id INT;
    v_konaklama_id INT;
    v_giris DATE;
    v_cikis DATE;
    v_gece INT;
    v_oda_tutar NUMERIC(12,2);
    v_durum TEXT;
    v_odeme_tip TEXT;
    v_odeme_tipleri TEXT[] := ARRAY['KREDI_KARTI', 'NAKIT', 'HAVALE', 'ONLINE'];
    v_slot_baslangic DATE;
    v_eklenen INT := 0;
    v_toplam_tutar NUMERIC(12,2);
    i INT;
    j INT;
    v_deneme INT;
    v_oda_temizlik_id INT;
    v_personel_ids INT[];
BEGIN
    SELECT ARRAY_AGG(oda_id ORDER BY oda_id) INTO v_oda_ids FROM Oda WHERE durum <> 'BAKIMDA';
    SELECT ARRAY_AGG(misafir_id ORDER BY misafir_id) INTO v_misafir_ids FROM Misafir;
    SELECT ARRAY_AGG(ek_hizmet_id ORDER BY ek_hizmet_id) INTO v_hizmet_ids FROM EkHizmet;
    SELECT ARRAY_AGG(personel_id ORDER BY personel_id) INTO v_personel_ids FROM Personel WHERE departman = 'Temizlik';

    -- A) Bugun giris, bugun cikis ve aktif konaklayan ozel kayitlar (Demo ve VIEW icin!)
    -- Bugun giris yapacak 3 misafir (Oda 101, 102, 103)
    FOR i IN 1..3 LOOP
        v_oda_id := v_oda_ids[i];
        v_misafir_id := v_misafir_ids[i]; -- ilk kisi demo misafir
        v_giris := CURRENT_DATE;
        v_cikis := CURRENT_DATE + (i + 1);
        SELECT oda_tipi_id INTO v_oda_tipi_id FROM Oda WHERE oda_id = v_oda_id;
        SELECT COALESCE(SUM(sf.fiyat), 0) INTO v_oda_tutar
        FROM generate_series(v_giris, v_cikis - INTERVAL '1 day', INTERVAL '1 day') g(t)
        LEFT JOIN SezonFiyati sf ON sf.oda_tipi_id = v_oda_tipi_id AND g.t::DATE >= sf.baslangic_tarihi AND g.t::DATE < sf.bitis_tarihi;

        INSERT INTO Rezervasyon (misafir_id, oda_id, giris_tarihi, cikis_tarihi, kisi_sayisi, toplam_tutar, durum, notlar)
        VALUES (v_misafir_id, v_oda_id, v_giris, v_cikis, 1, ROUND(v_oda_tutar, 2), 'ONAYLANDI', 'Bugun giris yapacak misafir');
        v_eklenen := v_eklenen + 1;
    END LOOP;

    -- Bugun cikis yapacak 3 aktif konaklama (Oda 104, 105, 106)
    FOR i IN 4..6 LOOP
        v_oda_id := v_oda_ids[i];
        v_misafir_id := v_misafir_ids[i];
        v_giris := CURRENT_DATE - 3;
        v_cikis := CURRENT_DATE;
        SELECT oda_tipi_id INTO v_oda_tipi_id FROM Oda WHERE oda_id = v_oda_id;
        SELECT COALESCE(SUM(sf.fiyat), 0) INTO v_oda_tutar
        FROM generate_series(v_giris, v_cikis - INTERVAL '1 day', INTERVAL '1 day') g(t)
        LEFT JOIN SezonFiyati sf ON sf.oda_tipi_id = v_oda_tipi_id AND g.t::DATE >= sf.baslangic_tarihi AND g.t::DATE < sf.bitis_tarihi;

        INSERT INTO Rezervasyon (misafir_id, oda_id, giris_tarihi, cikis_tarihi, kisi_sayisi, toplam_tutar, durum, notlar)
        VALUES (v_misafir_id, v_oda_id, v_giris, v_cikis, 2, ROUND(v_oda_tutar, 2), 'ONAYLANDI', 'Bugun cikis yapacak misafir')
        RETURNING rezervasyon_id INTO v_rez_id;

        -- Trigger trg_konaklama_oda_durumu otomatik olarak Oda='DOLU', Rezervasyon='GIRIS_YAPILDI' yapar
        INSERT INTO Konaklama (rezervasyon_id, gercek_giris_tarihi, durum)
        VALUES (v_rez_id, v_giris::TIMESTAMP + INTERVAL '14 hours', 'AKTIF')
        RETURNING konaklama_id INTO v_konaklama_id;

        SELECT birim_fiyat INTO v_hizmet_fiyat FROM EkHizmet WHERE ek_hizmet_id = 1;
        INSERT INTO KonaklamaHizmeti (konaklama_id, ek_hizmet_id, adet, birim_fiyat)
        VALUES (v_konaklama_id, 1, 2, v_hizmet_fiyat);

        CALL sp_konaklama_toplam_tutar_hesapla(v_konaklama_id, v_toplam_tutar);
        v_eklenen := v_eklenen + 1;
    END LOOP;

    -- Aktif konaklayan 3 misafir daha (Oda 201, 204, 403)
    FOR i IN 7..9 LOOP
        v_oda_id := CASE i WHEN 7 THEN v_oda_ids[7] WHEN 8 THEN v_oda_ids[10] ELSE v_oda_ids[20] END;
        v_misafir_id := v_misafir_ids[i];
        v_giris := CURRENT_DATE - 1;
        v_cikis := CURRENT_DATE + 3;
        SELECT oda_tipi_id INTO v_oda_tipi_id FROM Oda WHERE oda_id = v_oda_id;
        SELECT COALESCE(SUM(sf.fiyat), 0) INTO v_oda_tutar
        FROM generate_series(v_giris, v_cikis - INTERVAL '1 day', INTERVAL '1 day') g(t)
        LEFT JOIN SezonFiyati sf ON sf.oda_tipi_id = v_oda_tipi_id AND g.t::DATE >= sf.baslangic_tarihi AND g.t::DATE < sf.bitis_tarihi;

        INSERT INTO Rezervasyon (misafir_id, oda_id, giris_tarihi, cikis_tarihi, kisi_sayisi, toplam_tutar, durum, notlar)
        VALUES (v_misafir_id, v_oda_id, v_giris, v_cikis, 2, ROUND(v_oda_tutar, 2), 'ONAYLANDI', 'Aktif konaklayan misafir')
        RETURNING rezervasyon_id INTO v_rez_id;

        INSERT INTO Konaklama (rezervasyon_id, gercek_giris_tarihi, durum)
        VALUES (v_rez_id, v_giris::TIMESTAMP + INTERVAL '15 hours', 'AKTIF')
        RETURNING konaklama_id INTO v_konaklama_id;

        SELECT birim_fiyat INTO v_hizmet_fiyat FROM EkHizmet WHERE ek_hizmet_id = ((i % 5) + 1);
        INSERT INTO KonaklamaHizmeti (konaklama_id, ek_hizmet_id, adet, birim_fiyat)
        VALUES (v_konaklama_id, ((i % 5) + 1), 1, v_hizmet_fiyat);

        CALL sp_konaklama_toplam_tutar_hesapla(v_konaklama_id, v_toplam_tutar);
        v_eklenen := v_eklenen + 1;
    END LOOP;

    -- B) Gecmis 11 ay icin deterministik, cakismasiz 185+ tamamlanmis/iptal rezervasyon
    --    Her oda icin 9 farkli tarih dilimi = 23 oda x 9 = 207 rezervasyon adayi (toplam 216+)
    FOR i IN 1..array_length(v_oda_ids, 1) LOOP
        v_oda_id := v_oda_ids[i];
        SELECT oda_tipi_id INTO v_oda_tipi_id FROM Oda WHERE oda_id = v_oda_id;

        FOR j IN 0..8 LOOP
            -- Her slot 30 gunluk pencereye duser, cakisma olmaz
            v_giris := (CURRENT_DATE - ((j + 1) * 32) - ((i * 3) % 10))::DATE;
            v_gece := 2 + ((i + j) % 4);
            v_cikis := v_giris + v_gece;
            v_misafir_id := v_misafir_ids[((i * 11 + j * 7) % array_length(v_misafir_ids, 1)) + 1];

            -- Demo misafirin (1) birkac gecmis konaklamasi olsun
            IF (i IN (2, 5, 8) AND j = 1) THEN
                v_misafir_id := v_misafir_ids[1];
            END IF;

            SELECT COALESCE(SUM(sf.fiyat), 0) INTO v_oda_tutar
            FROM generate_series(v_giris, v_cikis - INTERVAL '1 day', INTERVAL '1 day') g(t)
            LEFT JOIN SezonFiyati sf ON sf.oda_tipi_id = v_oda_tipi_id AND g.t::DATE >= sf.baslangic_tarihi AND g.t::DATE < sf.bitis_tarihi;

            -- %10 iptal, %90 tamamlanmis konaklama
            IF ((i + j) % 10 = 0) THEN
                INSERT INTO Rezervasyon (misafir_id, oda_id, giris_tarihi, cikis_tarihi, kisi_sayisi, toplam_tutar, durum, notlar, olusturma_tarihi)
                VALUES (v_misafir_id, v_oda_id, v_giris, v_cikis, 1 + (i % 2), ROUND(v_oda_tutar, 2), 'IPTAL', 'Misafir talebiyle iptal edildi.', v_giris - INTERVAL '10 days');
            ELSE
                INSERT INTO Rezervasyon (misafir_id, oda_id, giris_tarihi, cikis_tarihi, kisi_sayisi, toplam_tutar, durum, notlar, olusturma_tarihi)
                VALUES (v_misafir_id, v_oda_id, v_giris, v_cikis, 1 + (i % 2), ROUND(v_oda_tutar, 2), 'TAMAMLANDI', 'Gecmis konaklama kaydi', v_giris - INTERVAL '12 days')
                RETURNING rezervasyon_id INTO v_rez_id;

                INSERT INTO Konaklama (rezervasyon_id, gercek_giris_tarihi, gercek_cikis_tarihi, toplam_tutar, durum)
                VALUES (
                    v_rez_id,
                    v_giris::TIMESTAMP + INTERVAL '14 hours',
                    v_cikis::TIMESTAMP + INTERVAL '11 hours',
                    ROUND(v_oda_tutar, 2),
                    'TAMAMLANDI'
                )
                RETURNING konaklama_id INTO v_konaklama_id;

                -- Bazi konaklamalara ek hizmet ekle
                IF ((i + j) % 2 = 0) THEN
                    SELECT birim_fiyat INTO v_hizmet_fiyat FROM EkHizmet WHERE ek_hizmet_id = v_hizmet_ids[((i + j) % array_length(v_hizmet_ids, 1)) + 1];
                    INSERT INTO KonaklamaHizmeti (konaklama_id, ek_hizmet_id, adet, birim_fiyat, islem_tarihi)
                    VALUES (
                        v_konaklama_id,
                        v_hizmet_ids[((i + j) % array_length(v_hizmet_ids, 1)) + 1],
                        1 + (j % 2),
                        v_hizmet_fiyat,
                        v_giris::TIMESTAMP + INTERVAL '19 hours'
                    );
                END IF;

                CALL sp_konaklama_toplam_tutar_hesapla(v_konaklama_id, v_toplam_tutar);

                v_odeme_tip := v_odeme_tipleri[((i + j) % array_length(v_odeme_tipleri, 1)) + 1];
                INSERT INTO Odeme (konaklama_id, tutar, odeme_tarihi, odeme_tipi, aciklama)
                VALUES (v_konaklama_id, v_toplam_tutar, v_cikis::TIMESTAMP + INTERVAL '11 hours', v_odeme_tip, 'Check-out tahsilati');
            END IF;
            v_eklenen := v_eklenen + 1;
        END LOOP;
    END LOOP;

    -- C) Gelecek 30-90 gun icin 20 onayli rezervasyon
    FOR i IN 1..20 LOOP
        v_oda_id := v_oda_ids[i];
        v_misafir_id := v_misafir_ids[((i * 3) % array_length(v_misafir_ids, 1)) + 1];
        IF i = 10 THEN v_misafir_id := v_misafir_ids[1]; END IF; -- demo misafir gelecek rezervasyonu
        v_giris := CURRENT_DATE + 10 + (i * 2);
        v_cikis := v_giris + (2 + (i % 3));
        SELECT oda_tipi_id INTO v_oda_tipi_id FROM Oda WHERE oda_id = v_oda_id;

        SELECT COALESCE(SUM(sf.fiyat), 0) INTO v_oda_tutar
        FROM generate_series(v_giris, v_cikis - INTERVAL '1 day', INTERVAL '1 day') g(t)
        LEFT JOIN SezonFiyati sf ON sf.oda_tipi_id = v_oda_tipi_id AND g.t::DATE >= sf.baslangic_tarihi AND g.t::DATE < sf.bitis_tarihi;

        INSERT INTO Rezervasyon (misafir_id, oda_id, giris_tarihi, cikis_tarihi, kisi_sayisi, toplam_tutar, durum, notlar)
        VALUES (v_misafir_id, v_oda_id, v_giris, v_cikis, 2, ROUND(v_oda_tutar, 2), 'ONAYLANDI', 'Ileri tarihli onayli rezervasyon');
        v_eklenen := v_eklenen + 1;
    END LOOP;

    -- Gecmis konaklamalarin trigger ile TEMIZLIKTE yapmis olabilecegi odalardan aktif olmayanlari BOS yap
    UPDATE Oda o
    SET durum = 'BOS'
    WHERE o.durum = 'TEMIZLIKTE'
      AND o.oda_numarasi <> '306'
      AND NOT EXISTS (
          SELECT 1 FROM Rezervasyon r
          INNER JOIN Konaklama k ON k.rezervasyon_id = r.rezervasyon_id
          WHERE r.oda_id = o.oda_id AND k.durum = 'AKTIF'
      );

    -- Ornek olarak 2 odayi (202, 301) TEMIZLIKTE birak (resepsiyon panelinde canli test icin)
    UPDATE Oda SET durum = 'TEMIZLIKTE' WHERE oda_numarasi IN ('202', '301');
    SELECT oda_id INTO v_oda_temizlik_id FROM Oda WHERE oda_numarasi = '202';
    INSERT INTO TemizlikKaydi (oda_id, personel_id, temizlik_tarihi, durum, notlar)
    VALUES (v_oda_temizlik_id, v_personel_ids[1], CURRENT_TIMESTAMP - INTERVAL '1 hour', 'PLANLANDI', 'Check-out sonrasi temizlik bekliyor.');

    RAISE NOTICE 'Toplam uretilen rezervasyon sayisi: %', v_eklenen;
END;
$$;

-- 9. Ornek e-posta bildirimleri
INSERT INTO EpostaBildirim (alici_eposta, konu, icerik, durum) VALUES
('misafir@otel.com', 'Rezervasyon Onayi', 'Sayin Deniz Arslan, bugunku girisiniz icin rezervasyonunuz onaylanmistir.', 'GONDERILDI'),
('yonetici@otel.com', 'Gunluk Doluluk Ozeti', 'Gunluk giris/cikis raporu sistemde hazirdir.', 'GONDERILDI');



