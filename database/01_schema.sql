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
