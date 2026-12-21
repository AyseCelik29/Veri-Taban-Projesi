package com.otel.rezervasyon.service;

import com.otel.rezervasyon.dto.ApiDtos.*;
import com.otel.rezervasyon.entity.*;
import com.otel.rezervasyon.repository.*;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.*;

@Service
public class YonetimService {

    private final OdaTipiRepository odaTipiRepository;
    private final OdaRepository odaRepository;
    private final SezonFiyatiRepository sezonFiyatiRepository;
    private final EkHizmetRepository ekHizmetRepository;
    private final PersonelRepository personelRepository;
    private final KullaniciRepository kullaniciRepository;
    private final TemizlikKaydiRepository temizlikKaydiRepository;
    private final StoredProcedureRepository spRepository;
    private final PasswordEncoder passwordEncoder;

    public YonetimService(
            OdaTipiRepository odaTipiRepository,
            OdaRepository odaRepository,
            SezonFiyatiRepository sezonFiyatiRepository,
            EkHizmetRepository ekHizmetRepository,
            PersonelRepository personelRepository,
            KullaniciRepository kullaniciRepository,
            TemizlikKaydiRepository temizlikKaydiRepository,
            StoredProcedureRepository spRepository,
            PasswordEncoder passwordEncoder) {
        this.odaTipiRepository = odaTipiRepository;
        this.odaRepository = odaRepository;
        this.sezonFiyatiRepository = sezonFiyatiRepository;
        this.ekHizmetRepository = ekHizmetRepository;
        this.personelRepository = personelRepository;
        this.kullaniciRepository = kullaniciRepository;
        this.temizlikKaydiRepository = temizlikKaydiRepository;
        this.spRepository = spRepository;
        this.passwordEncoder = passwordEncoder;
    }

    // --- Oda Tipi CRUD ---
    public List<OdaTipi> odaTipleri() { return odaTipiRepository.findAll(); }

    @Transactional
    public OdaTipi odaTipiKaydet(Integer id, OdaTipiRequest req) {
        OdaTipi ot = id == null ? new OdaTipi() : odaTipiRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Oda tipi bulunamadi."));
        ot.setTipAdi(req.tipAdi().trim());
        ot.setKapasite(req.kapasite());
        ot.setAciklama(req.aciklama());
        return odaTipiRepository.saveAndFlush(ot);
    }

    @Transactional
    public void odaTipiSil(Integer id) { odaTipiRepository.deleteById(id); }

    // --- Oda CRUD ---
    public List<Oda> odalar() { return odaRepository.findAllByOrderByOdaNumarasiAsc(); }

    @Transactional
    public Oda odaKaydet(Integer id, OdaRequest req) {
        Oda oda = id == null ? new Oda() : odaRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Oda bulunamadi."));
        OdaTipi ot = odaTipiRepository.findById(req.odaTipiId())
                .orElseThrow(() -> new IllegalArgumentException("Oda tipi bulunamadi."));
        oda.setOdaNumarasi(req.odaNumarasi().trim());
        oda.setOdaTipi(ot);
        oda.setKat(req.kat());
        if (req.durum() != null && !req.durum().isBlank()) {
            oda.setDurum(req.durum().toUpperCase());
        }
        return odaRepository.saveAndFlush(oda);
    }

    @Transactional
    public void odaSil(Integer id) { odaRepository.deleteById(id); }

    // --- Sezon Fiyati CRUD ---
    public List<SezonFiyati> sezonFiyatlari() {
        return sezonFiyatiRepository.findAllByOrderByOdaTipiOdaTipiIdAscBaslangicTarihiAsc();
    }

    @Transactional
    public SezonFiyati sezonFiyatiKaydet(Integer id, SezonFiyatiRequest req) {
        SezonFiyati sf = id == null ? new SezonFiyati() : sezonFiyatiRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Sezon fiyati bulunamadi."));
        OdaTipi ot = odaTipiRepository.findById(req.odaTipiId())
                .orElseThrow(() -> new IllegalArgumentException("Oda tipi bulunamadi."));
        sf.setOdaTipi(ot);
        sf.setSezonAdi(req.sezonAdi().trim());
        sf.setBaslangicTarihi(req.baslangicTarihi());
        sf.setBitisTarihi(req.bitisTarihi());
        sf.setFiyat(req.fiyat());
        return sezonFiyatiRepository.saveAndFlush(sf);
    }

    @Transactional
    public void sezonFiyatiSil(Integer id) { sezonFiyatiRepository.deleteById(id); }

    // --- Ek Hizmet CRUD ---
    public List<EkHizmet> ekHizmetler() { return ekHizmetRepository.findAllByOrderByEkHizmetIdAsc(); }

    @Transactional
    public EkHizmet ekHizmetKaydet(Integer id, EkHizmetRequest req) {
        EkHizmet eh = id == null ? new EkHizmet() : ekHizmetRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Ek hizmet bulunamadi."));
        eh.setHizmetAdi(req.hizmetAdi().trim());
        eh.setAciklama(req.aciklama());
        eh.setBirimFiyat(req.birimFiyat());
        eh.setAktif(req.aktif() != null ? req.aktif() : true);
        return ekHizmetRepository.saveAndFlush(eh);
    }

    @Transactional
    public void ekHizmetSil(Integer id) { ekHizmetRepository.deleteById(id); }

    // --- Personel CRUD ---
    public List<Personel> personeller() { return personelRepository.findAll(); }

    @Transactional
    public Personel personelKaydet(Integer id, PersonelRequest req) {
        if (id == null) {
            if (req.sifre() == null || req.sifre().length() < 6) {
                throw new IllegalArgumentException("Yeni personel icin en az 6 karakterli sifre zorunludur.");
            }
            if (kullaniciRepository.existsByEPostaIgnoreCase(req.ePosta().trim())) {
                throw new IllegalStateException("Bu e-posta adresi zaten kullaniliyor.");
            }
            Kullanici k = new Kullanici();
            k.setAd(req.ad().trim());
            k.setSoyad(req.soyad().trim());
            k.setEPosta(req.ePosta().trim().toLowerCase());
            k.setSifreHash(passwordEncoder.encode(req.sifre()));
            k.setRol(req.rol().toUpperCase());
            k.setAktif(true);
            k = kullaniciRepository.saveAndFlush(k);

            Personel p = new Personel();
            p.setKullanici(k);
            p.setUnvan(req.unvan().trim());
            p.setDepartman(req.departman().trim());
            p.setMaas(req.maas());
            p.setIseBaslamaTarihi(req.iseBaslamaTarihi() != null ? req.iseBaslamaTarihi() : LocalDate.now());
            return personelRepository.saveAndFlush(p);
        } else {
            Personel p = personelRepository.findById(id)
                    .orElseThrow(() -> new IllegalArgumentException("Personel bulunamadi."));
            Kullanici k = p.getKullanici();
            k.setAd(req.ad().trim());
            k.setSoyad(req.soyad().trim());
            k.setEPosta(req.ePosta().trim().toLowerCase());
            k.setRol(req.rol().toUpperCase());
            if (req.sifre() != null && req.sifre().length() >= 6) {
                k.setSifreHash(passwordEncoder.encode(req.sifre()));
            }
            kullaniciRepository.saveAndFlush(k);

            p.setUnvan(req.unvan().trim());
            p.setDepartman(req.departman().trim());
            p.setMaas(req.maas());
            if (req.iseBaslamaTarihi() != null) p.setIseBaslamaTarihi(req.iseBaslamaTarihi());
            return personelRepository.saveAndFlush(p);
        }
    }

    @Transactional
    public void personelSil(Integer id) {
        Personel p = personelRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Personel bulunamadi."));
        Integer kullaniciId = p.getKullanici().getKullaniciId();
        personelRepository.delete(p);
        kullaniciRepository.deleteById(kullaniciId);
    }

    // --- Temizlik Kaydi ---
    public List<TemizlikKaydi> temizlikKayitlari() {
        return temizlikKaydiRepository.findAllByOrderByTemizlikTarihiDesc();
    }

    @Transactional
    public TemizlikKaydi temizlikKaydet(TemizlikRequest req) {
        Oda oda = odaRepository.findById(req.odaId())
                .orElseThrow(() -> new IllegalArgumentException("Oda bulunamadi."));
        Personel personel = personelRepository.findById(req.personelId())
                .orElseThrow(() -> new IllegalArgumentException("Personel bulunamadi."));
        TemizlikKaydi tk = new TemizlikKaydi();
        tk.setOda(oda);
        tk.setPersonel(personel);
        tk.setDurum(req.durum().toUpperCase());
        tk.setNotlar(req.notlar());
        tk.setTemizlikTarihi(LocalDateTime.now());
        // Trigger trg_temizlik_oda_durumu TAMAMLANDI ise TEMIZLIKTE odayi BOS yapar
        return temizlikKaydiRepository.saveAndFlush(tk);
    }

    // --- Raporlar (Stored Procedure & View) ---
    public Map<String, Object> aylikRapor(int yil, int ay) {
        return spRepository.callAylikDolulukGelirRaporu(yil, ay);
    }

    public List<Map<String, Object>> son12AyRaporu() {
        List<Map<String, Object>> liste = new ArrayList<>();
        LocalDate simdi = LocalDate.now();
        for (int i = 11; i >= 0; i--) {
            LocalDate d = simdi.minusMonths(i);
            Map<String, Object> rapor = spRepository.callAylikDolulukGelirRaporu(d.getYear(), d.getMonthValue());
            liste.add(rapor);
        }
        return liste;
    }

    public List<Map<String, Object>> odaTipiGelirOzeti() {
        return spRepository.getOdaTipiGelirOzetiView();
    }
}
