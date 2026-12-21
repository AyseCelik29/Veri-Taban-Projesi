package com.otel.rezervasyon.service;

import com.otel.rezervasyon.dto.ApiDtos.RezervasyonRequest;
import com.otel.rezervasyon.entity.Misafir;
import com.otel.rezervasyon.entity.Oda;
import com.otel.rezervasyon.entity.Rezervasyon;
import com.otel.rezervasyon.repository.MisafirRepository;
import com.otel.rezervasyon.repository.OdaRepository;
import com.otel.rezervasyon.repository.RezervasyonRepository;
import com.otel.rezervasyon.repository.StoredProcedureRepository;
import com.otel.rezervasyon.security.UserPrincipal;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@Service
public class RezervasyonService {

    private final RezervasyonRepository rezervasyonRepository;
    private final OdaRepository odaRepository;
    private final MisafirRepository misafirRepository;
    private final StoredProcedureRepository spRepository;
    private final EmailService emailService;

    public RezervasyonService(
            RezervasyonRepository rezervasyonRepository,
            OdaRepository odaRepository,
            MisafirRepository misafirRepository,
            StoredProcedureRepository spRepository,
            EmailService emailService) {
        this.rezervasyonRepository = rezervasyonRepository;
        this.odaRepository = odaRepository;
        this.misafirRepository = misafirRepository;
        this.spRepository = spRepository;
        this.emailService = emailService;
    }

    public List<Map<String, Object>> musaitOdalariAra(LocalDate giris, LocalDate cikis, Integer odaTipiId) {
        if (cikis == null || giris == null || !cikis.isAfter(giris)) {
            throw new IllegalArgumentException("Cikis tarihi giris tarihinden buyuk olmalidir.");
        }
        return spRepository.callMusaitOdalariGetir(giris, cikis, odaTipiId);
    }

    public List<Rezervasyon> tumRezervasyonlar() {
        return rezervasyonRepository.findAllByOrderByOlusturmaTarihiDesc();
    }

    public List<Rezervasyon> benimRezervasyonlarim(UserPrincipal principal) {
        Misafir misafir = misafirRepository.findByKullaniciKullaniciId(principal.getKullaniciId())
                .orElseThrow(() -> new IllegalArgumentException("Misafir profili bulunamadi."));
        return rezervasyonRepository.findByMisafirMisafirIdOrderByGirisTarihiDesc(misafir.getMisafirId());
    }

    /**
     * Rezervasyon olusturma:
     * - Fiyat her gecenin sezon fiyatinin toplami olarak SP ile hesaplanir.
     * - Cakisan tarih kontrolu PostgreSQL trigger (trg_rezervasyon_cakisma_kontrol) tarafindan yapilir!
     * - Insert sonrasi IslemLog kaydi PostgreSQL trigger (trg_rezervasyon_log) tarafindan yazilir!
     */
    @Transactional
    public Rezervasyon olustur(RezervasyonRequest req, UserPrincipal principal) {
        if (!req.cikisTarihi().isAfter(req.girisTarihi())) {
            throw new IllegalArgumentException("Cikis tarihi giris tarihinden buyuk olmalidir.");
        }

        Oda oda = odaRepository.findById(req.odaId())
                .orElseThrow(() -> new IllegalArgumentException("Oda bulunamadi: " + req.odaId()));

        Misafir misafir;
        if ("MISAFIR".equals(principal.getRol()) || req.misafirId() == null) {
            misafir = misafirRepository.findByKullaniciKullaniciId(principal.getKullaniciId())
                    .orElseThrow(() -> new IllegalArgumentException("Misafir profili bulunamadi. Personel iseniz misafirId seciniz."));
        } else {
            misafir = misafirRepository.findById(req.misafirId())
                    .orElseThrow(() -> new IllegalArgumentException("Misafir bulunamadi: " + req.misafirId()));
        }

        int kisiSayisi = req.kisiSayisi() != null ? req.kisiSayisi() : 1;
        if (kisiSayisi > oda.getOdaTipi().getKapasite()) {
            throw new IllegalArgumentException("Kisi sayisi oda kapasitesini (" + oda.getOdaTipi().getKapasite() + ") asamaz.");
        }

        // Her gecenin sezon fiyatini PostgreSQL SP uzerinden hesapla
        BigDecimal toplamTutar = spRepository.callRezervasyonFiyatHesapla(oda.getOdaId(), req.girisTarihi(), req.cikisTarihi());

        Rezervasyon rez = new Rezervasyon();
        rez.setMisafir(misafir);
        rez.setOda(oda);
        rez.setGirisTarihi(req.girisTarihi());
        rez.setCikisTarihi(req.cikisTarihi());
        rez.setKisiSayisi(kisiSayisi);
        rez.setToplamTutar(toplamTutar);
        rez.setDurum("ONAYLANDI");
        rez.setNotlar(req.notlar());

        // Flush edildiginde trg_rezervasyon_cakisma_kontrol calisir; cakisma varsa SQLState 23505 firlatir!
        Rezervasyon saved = rezervasyonRepository.saveAndFlush(rez);

        emailService.bildirimGonder(
                misafir.getKullanici().getEPosta(),
                "Rezervasyon Onayi #" + saved.getRezervasyonId(),
                String.format("Sayin %s %s, %s numarali oda icin %s - %s tarihli rezervasyonunuz onaylandi. Toplam: %s TL.",
                        misafir.getKullanici().getAd(), misafir.getKullanici().getSoyad(),
                        oda.getOdaNumarasi(), req.girisTarihi(), req.cikisTarihi(), toplamTutar)
        );
        return saved;
    }

    @Transactional
    public Rezervasyon iptalEt(Integer id, UserPrincipal principal) {
        Rezervasyon rez = rezervasyonRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Rezervasyon bulunamadi."));

        if ("MISAFIR".equals(principal.getRol())) {
            if (!rez.getMisafir().getKullanici().getKullaniciId().equals(principal.getKullaniciId())) {
                throw new IllegalStateException("Sadece kendi rezervasyonunuzu iptal edebilirsiniz.");
            }
        }
        if ("GIRIS_YAPILDI".equals(rez.getDurum()) || "TAMAMLANDI".equals(rez.getDurum())) {
            throw new IllegalStateException("Giris yapilmis veya tamamlanmis rezervasyon iptal edilemez.");
        }

        rez.setDurum("IPTAL");
        Rezervasyon saved = rezervasyonRepository.saveAndFlush(rez);

        emailService.bildirimGonder(
                rez.getMisafir().getKullanici().getEPosta(),
                "Rezervasyon Iptali #" + saved.getRezervasyonId(),
                String.format("%s numarali oda icin %s - %s tarihli rezervasyonunuz iptal edilmistir.",
                        rez.getOda().getOdaNumarasi(), rez.getGirisTarihi(), rez.getCikisTarihi())
        );
        return saved;
    }

    @Transactional
    public void sil(Integer id) {
        rezervasyonRepository.deleteById(id);
    }
}
