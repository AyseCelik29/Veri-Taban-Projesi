package com.otel.rezervasyon.service;

import com.otel.rezervasyon.dto.ApiDtos.*;
import com.otel.rezervasyon.entity.*;
import com.otel.rezervasyon.repository.*;
import com.otel.rezervasyon.security.UserPrincipal;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

@Service
public class KonaklamaService {

    private final KonaklamaRepository konaklamaRepository;
    private final RezervasyonRepository rezervasyonRepository;
    private final EkHizmetRepository ekHizmetRepository;
    private final KonaklamaHizmetiRepository konaklamaHizmetiRepository;
    private final OdemeRepository odemeRepository;
    private final MisafirRepository misafirRepository;
    private final StoredProcedureRepository spRepository;
    private final EmailService emailService;

    public KonaklamaService(
            KonaklamaRepository konaklamaRepository,
            RezervasyonRepository rezervasyonRepository,
            EkHizmetRepository ekHizmetRepository,
            KonaklamaHizmetiRepository konaklamaHizmetiRepository,
            OdemeRepository odemeRepository,
            MisafirRepository misafirRepository,
            StoredProcedureRepository spRepository,
            EmailService emailService) {
        this.konaklamaRepository = konaklamaRepository;
        this.rezervasyonRepository = rezervasyonRepository;
        this.ekHizmetRepository = ekHizmetRepository;
        this.konaklamaHizmetiRepository = konaklamaHizmetiRepository;
        this.odemeRepository = odemeRepository;
        this.misafirRepository = misafirRepository;
        this.spRepository = spRepository;
        this.emailService = emailService;
    }

    public List<Konaklama> tumKonaklamalar(String durum) {
        if (durum != null && !durum.isBlank()) {
            return konaklamaRepository.findByDurumOrderByGercekGirisTarihiDesc(durum.toUpperCase());
        }
        return konaklamaRepository.findAllByOrderByGercekGirisTarihiDesc();
    }

    public List<Konaklama> benimKonaklamalarim(UserPrincipal principal) {
        Misafir misafir = misafirRepository.findByKullaniciKullaniciId(principal.getKullaniciId())
                .orElseThrow(() -> new IllegalArgumentException("Misafir profili bulunamadi."));
        return konaklamaRepository.findByRezervasyonMisafirMisafirIdOrderByGercekGirisTarihiDesc(misafir.getMisafirId());
    }

    public Map<String, Object> detay(Integer konaklamaId) {
        Konaklama k = konaklamaRepository.findById(konaklamaId)
                .orElseThrow(() -> new IllegalArgumentException("Konaklama bulunamadi."));
        BigDecimal guncelToplam = spRepository.callKonaklamaToplamTutarHesapla(konaklamaId);
        List<KonaklamaHizmeti> hizmetler = konaklamaHizmetiRepository.findByKonaklamaKonaklamaIdOrderByIslemTarihiDesc(konaklamaId);
        List<Odeme> odemeler = odemeRepository.findByKonaklamaKonaklamaIdOrderByOdemeTarihiDesc(konaklamaId);

        BigDecimal odenen = odemeler.stream()
                .map(Odeme::getTutar)
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        Map<String, Object> map = new LinkedHashMap<>();
        map.put("konaklama", k);
        map.put("hesaplananToplam", guncelToplam);
        map.put("odenenToplam", odenen);
        map.put("kalanTutar", guncelToplam.subtract(odenen).max(BigDecimal.ZERO));
        map.put("hizmetler", hizmetler);
        map.put("odemeler", odemeler);
        return map;
    }

    /**
     * Check-in islemi:
     * Konaklama kaydi olusturulur -> trg_konaklama_oda_durumu otomatik olarak
     * Oda.durum = 'DOLU' ve Rezervasyon.durum = 'GIRIS_YAPILDI' yapar.
     */
    @Transactional
    public Konaklama checkIn(Integer rezervasyonId) {
        Rezervasyon rez = rezervasyonRepository.findById(rezervasyonId)
                .orElseThrow(() -> new IllegalArgumentException("Rezervasyon bulunamadi: " + rezervasyonId));

        if ("IPTAL".equals(rez.getDurum()) || "TAMAMLANDI".equals(rez.getDurum())) {
            throw new IllegalStateException("Bu rezervasyon icin check-in yapilamaz. Durum: " + rez.getDurum());
        }
        if (konaklamaRepository.findByRezervasyonRezervasyonId(rezervasyonId).isPresent()) {
            throw new IllegalStateException("Bu rezervasyon icin zaten check-in yapilmis.");
        }

        Konaklama konaklama = new Konaklama();
        konaklama.setRezervasyon(rez);
        konaklama.setGercekGirisTarihi(LocalDateTime.now());
        konaklama.setDurum("AKTIF");
        konaklama.setToplamTutar(rez.getToplamTutar());
        Konaklama saved = konaklamaRepository.saveAndFlush(konaklama);

        // SP ile kesin toplam tutari hesapla ve guncelle
        BigDecimal toplam = spRepository.callKonaklamaToplamTutarHesapla(saved.getKonaklamaId());
        saved.setToplamTutar(toplam);

        emailService.bildirimGonder(
                rez.getMisafir().getKullanici().getEPosta(),
                "Check-in Tamamlandi - Oda " + rez.getOda().getOdaNumarasi(),
                "Sayin " + rez.getMisafir().getKullanici().getAd() + ", hos geldiniz! Girisiniz tamamlanmistir."
        );
        return saved;
    }

    /**
     * Ek hizmet ekleme (KonaklamaHizmeti) ve SP ile konaklama toplam tutarini guncelleme.
     */
    @Transactional
    public Map<String, Object> hizmetEkle(Integer konaklamaId, KonaklamaHizmetiRequest req) {
        Konaklama konaklama = konaklamaRepository.findById(konaklamaId)
                .orElseThrow(() -> new IllegalArgumentException("Konaklama bulunamadi."));
        if (!"AKTIF".equals(konaklama.getDurum())) {
            throw new IllegalStateException("Sadece aktif konaklamalara ek hizmet eklenebilir.");
        }
        EkHizmet hizmet = ekHizmetRepository.findById(req.ekHizmetId())
                .orElseThrow(() -> new IllegalArgumentException("Ek hizmet bulunamadi."));

        KonaklamaHizmeti kh = new KonaklamaHizmeti();
        kh.setKonaklama(konaklama);
        kh.setEkHizmet(hizmet);
        kh.setAdet(req.adet());
        kh.setBirimFiyat(hizmet.getBirimFiyat());
        kh.setIslemTarihi(LocalDateTime.now());
        kh = konaklamaHizmetiRepository.saveAndFlush(kh);

        BigDecimal yeniToplam = spRepository.callKonaklamaToplamTutarHesapla(konaklamaId);

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("eklenenHizmet", kh);
        result.put("yeniToplamTutar", yeniToplam);
        return result;
    }

    /**
     * Odeme ekleme (Ara odeme veya tahsilat). Insert sonrasi trg_odeme_log calisir.
     */
    @Transactional
    public Odeme odemeEkle(OdemeRequest req) {
        Konaklama konaklama = konaklamaRepository.findById(req.konaklamaId())
                .orElseThrow(() -> new IllegalArgumentException("Konaklama bulunamadi."));
        Odeme odeme = new Odeme();
        odeme.setKonaklama(konaklama);
        odeme.setTutar(req.tutar());
        odeme.setOdemeTipi(req.odemeTipi().toUpperCase());
        odeme.setAciklama(req.aciklama());
        odeme.setOdemeTarihi(LocalDateTime.now());
        return odemeRepository.saveAndFlush(odeme);
    }

    public List<Odeme> tumOdemeler() {
        return odemeRepository.findAllByOrderByOdemeTarihiDesc();
    }

    /**
     * KRITIK TRANSACTION (ACID):
     * Check-out tek bir transaction icinde gerceklesir:
     *   1) sp_konaklama_toplam_tutar_hesapla ile toplam tutar hesaplanir
     *   2) Konaklama kapatilir (durum='TAMAMLANDI', gercek_cikis_tarihi=NOW())
     *      -> trg_konaklama_oda_durumu otomatik olarak Oda='TEMIZLIKTE' & Rezervasyon='TAMAMLANDI' yapar
     *   3) Kalan bakiye varsa Odeme kaydedilir -> trg_odeme_log IslemLog'a yazar
     *   4) simulateError=true ise odeme adimindan sonra hata firlatilir ve TUM adimlar ROLLBACK edilir!
     */
    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> checkOut(Integer konaklamaId, CheckOutRequest req) {
        Konaklama konaklama = konaklamaRepository.findById(konaklamaId)
                .orElseThrow(() -> new IllegalArgumentException("Konaklama bulunamadi: " + konaklamaId));

        if (!"AKTIF".equals(konaklama.getDurum())) {
            throw new IllegalStateException("Bu konaklama zaten kapatilmis.");
        }

        // Adim 1: SP ile kesin toplam tutari hesapla (sezon fiyatlari + ek hizmetler)
        BigDecimal toplamTutar = spRepository.callKonaklamaToplamTutarHesapla(konaklamaId);

        BigDecimal odenenOnceki = odemeRepository.findByKonaklamaKonaklamaIdOrderByOdemeTarihiDesc(konaklamaId)
                .stream()
                .map(Odeme::getTutar)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal kalanTutar = toplamTutar.subtract(odenenOnceki).max(BigDecimal.ZERO);

        // Adim 2: Konaklamayi kapat (Trigger odayi TEMIZLIKTE, rezervasyonu TAMAMLANDI yapar)
        konaklama.setGercekCikisTarihi(LocalDateTime.now());
        konaklama.setDurum("TAMAMLANDI");
        konaklama.setToplamTutar(toplamTutar);
        konaklamaRepository.saveAndFlush(konaklama);

        // Adim 3: Kalan tutar varsa odemeyi kaydet (Trigger IslemLog'a yazar)
        Odeme kayitliOdeme = null;
        if (kalanTutar.compareTo(BigDecimal.ZERO) > 0) {
            Odeme odeme = new Odeme();
            odeme.setKonaklama(konaklama);
            odeme.setTutar(kalanTutar);
            odeme.setOdemeTipi(req.odemeTipi().toUpperCase());
            odeme.setOdemeTarihi(LocalDateTime.now());
            odeme.setAciklama(req.aciklama() != null && !req.aciklama().isBlank()
                    ? req.aciklama()
                    : "Check-out kapanis tahsilati");
            kayitliOdeme = odemeRepository.saveAndFlush(odeme);
        }

        // Adim 4: Demo/Video icin ROLLBACK testi
        if (Boolean.TRUE.equals(req.simulateError())) {
            throw new RuntimeException(
                    "ROLLBACK TESTI BASARILI: Odeme adiminda simule edilen hata olustu! " +
                    "Konaklama kapatma, oda durumu degisikligi ve odeme kaydinin tamami geri alindi (ROLLBACK).");
        }

        // E-posta bildirimi
        Rezervasyon rez = konaklama.getRezervasyon();
        emailService.bildirimGonder(
                rez.getMisafir().getKullanici().getEPosta(),
                "Check-out ve Fatura Ozeti - Oda " + rez.getOda().getOdaNumarasi(),
                String.format("Sayin %s %s, konaklamaniz tamamlanmistir. Toplam Tutar: %s TL. Bizi tercih ettiginiz icin tesekkur ederiz.",
                        rez.getMisafir().getKullanici().getAd(), rez.getMisafir().getKullanici().getSoyad(), toplamTutar)
        );

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("mesaj", "Check-out islemi tek TRANSACTION icinde basariyla tamamlandi.");
        result.put("konaklamaId", konaklamaId);
        result.put("odaDurumu", "TEMIZLIKTE (Trigger tarafindan guncellendi)");
        result.put("toplamTutar", toplamTutar);
        result.put("tahsilEdilenKalan", kalanTutar);
        result.put("odeme", kayitliOdeme);
        return result;
    }
}
