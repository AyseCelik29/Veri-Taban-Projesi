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
