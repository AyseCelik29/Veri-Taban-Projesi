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
