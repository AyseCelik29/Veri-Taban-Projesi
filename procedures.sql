-- SP 1: Tarih araligi + oda tipine gore bos odalari getirme
-- Kullanim:
--   BEGIN;
--   CALL sp_musait_odalari_getir('2026-07-10', '2026-07-15', 1, 'cur_odalar');
--   FETCH ALL FROM cur_odalar;
--   COMMIT;

CREATE OR REPLACE PROCEDURE sp_musait_odalari_getir(
p_giris_tarihi DATE,
p_cikis_tarihi DATE,
p_oda_tipi_id INT,
INOUT p_cursor REFCURSOR)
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
ot.oda_tipi_id,
ot.tip_adi,
ot.kapasite,
o.durum AS guncel_oda_durumu,
    (
        SELECT COALESCE(SUM(sf.fiyat), 0)
        FROM generate_series(p_giris_tarihi, p_cikis_tarihi - INTERVAL '1 day', INTERVAL '1 day') AS gun(tarih)
        LEFT JOIN SezonFiyati sf
             ON sf.oda_tipi_id = o.oda_tipi_id
             AND gun.tarih::DATE >= sf.baslangic_tarihi
             AND gun.tarih::DATE < sf.bitis_tarihi
            ) AS donem_toplam_oda_tutari
        FROM Oda o
        INNER JOIN OdaTipi ot ON ot.oda_tipi_id = o.oda_tipi_id
        WHERE o.oda_tipi_id = p_oda_tipi_id
             AND o.durum <> 'BAKIMDA'
             AND NOT EXISTS (
                SELECT 1
                FROM Rezervasyon r
                WHERE r.oda_id = o.oda_id
                  AND r.durum IN ('BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI')
                  AND p_giris_tarihi < r.cikis_tarihi
                  AND p_cikis_tarihi > r.giris_tarihi
          )
ORDER BY o.oda_numarasi;
END;
$$;


 
-- SP 2: Konaklama toplam tutarini hesaplama
-- (Her gecenin sezon fiyatlari toplami + ek hizmetler)
-- Kullanim:
--   CALL sp_konaklama_toplam_tutar_hesapla(1, 0);
 
CREATE OR REPLACE PROCEDURE sp_konaklama_toplam_tutar_hesapla(
p_konaklama_id INT,
INOUT p_toplam_tutar NUMERIC(12, 2) DEFAULT 0.00)
LANGUAGE plpgsql
AS $$
DECLARE
v_oda_tipi_id INT;
v_giris_tarihi DATE;
v_cikis_tarihi DATE;
v_oda_tutari NUMERIC(12, 2) := 0.00;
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



-- SP 3: Aylik doluluk orani ve gelir raporu
-- Kullanim:
--   BEGIN;
--   CALL sp_aylik_doluluk_gelir_raporu(2026, 7, 'cur_rapor');
--   FETCH ALL FROM cur_rapor;
--   COMMIT;

CREATE OR REPLACE PROCEDURE sp_aylik_doluluk_gelir_raporu(
p_yil INT,
p_ay INT,
INOUT p_cursor REFCURSOR
)
LANGUAGE plpgsql
AS $$
DECLARE
v_ay_basi DATE;
v_ay_sonu DATE;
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
            COALESCE(SUM(od.tutar), 0.00) AS toplam_tahsilat_geliri
            FROM Odeme od
            WHERE od.odeme_tarihi >= v_ay_basi::TIMESTAMP
              AND od.odeme_tarihi < v_ay_sonu::TIMESTAMP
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
            goz.toplam_tahsilat_geliri
        FROM doluluk_ozet doz
        CROSS JOIN gelir_ozet goz;
END;
$$;


