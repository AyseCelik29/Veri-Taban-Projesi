-- TRIGGER 1: Ayni odada cakisan tarihli rezervasyonu engelleme

CREATE OR REPLACE FUNCTION fn_rezervasyon_cakisma_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
-- Yeni veya guncellenen rezervasyon IPTAL degilse cakisma ara
IF NEW.durum <> 'IPTAL' THEN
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

    -- Check-out: Konaklama kapatildiginda veya gercek cikis tarihi girildiginde odayi TEMIZLIKTE yap
ELSIF TG_OP = 'UPDATE' AND (
        (NEW.durum = 'TAMAMLANDI' AND OLD.durum <> 'TAMAMLANDI')
        OR (NEW.gercek_cikis_tarihi IS NOT NULL AND OLD.gercek_cikis_tarihi IS NULL)
    ) THEN
        UPDATE Oda
        SET durum = 'TEMIZLIKTE'
        WHERE oda_id = v_oda_id;
END IF;

    RETURN NEW;
END;
$$;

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
            v_aciklama := format('Yeni rezervasyon olusturuldu. Oda ID: %s, Misafir ID: %s, Tarih: %s -> %s, Durum: %s',
                NEW.oda_id, NEW.misafir_id, NEW.giris_tarihi, NEW.cikis_tarihi, NEW.durum);
        ELSIF TG_OP = 'UPDATE' THEN
            v_aciklama := format('Rezervasyon guncellendi. Durum: %s -> %s, Tarih: %s -> %s',
                OLD.durum, NEW.durum, OLD.giris_tarihi || '/' || OLD.cikis_tarihi, NEW.giris_tarihi || '/' || NEW.cikis_tarihi);
        ELSIF TG_OP = 'DELETE' THEN
            v_aciklama := format('Rezervasyon silindi. Oda ID: %s, Misafir ID: %s, Tarih: %s -> %s',
                OLD.oda_id, OLD.misafir_id, OLD.giris_tarihi, OLD.cikis_tarihi);
        END IF;

ELSIF TG_TABLE_NAME = 'odeme' THEN
        v_kayit_id := COALESCE(NEW.odeme_id, OLD.odeme_id);

        IF TG_OP = 'INSERT' THEN
            v_aciklama := format('Yeni odeme alindi. Konaklama ID: %s, Tutar: %s, Tip: %s',
                NEW.konaklama_id, NEW.tutar, NEW.odeme_tipi);
        ELSIF TG_OP = 'UPDATE' THEN
            v_aciklama := format('Odeme guncellendi. Tutar: %s -> %s, Tip: %s -> %s',
                OLD.tutar, NEW.tutar, OLD.odeme_tipi, NEW.odeme_tipi);
        ELSIF TG_OP = 'DELETE' THEN
            v_aciklama := format('Odeme silindi. Konaklama ID: %s, Tutar: %s',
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

CREATE TRIGGER trg_rezervasyon_log
AFTER INSERT OR UPDATE OR DELETE ON Rezervasyon
FOR EACH ROW
EXECUTE FUNCTION fn_islem_log_kaydet();

CREATE TRIGGER trg_odeme_log
AFTER INSERT OR UPDATE OR DELETE ON Odeme
FOR EACH ROW
EXECUTE FUNCTION fn_islem_log_kaydet();