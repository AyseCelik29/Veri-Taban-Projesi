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
