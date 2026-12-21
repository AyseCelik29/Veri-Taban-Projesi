package com.otel.rezervasyon.controller;

import com.otel.rezervasyon.dto.ApiDtos.*;
import com.otel.rezervasyon.entity.*;
import com.otel.rezervasyon.repository.EpostaBildirimRepository;
import com.otel.rezervasyon.repository.IslemLogRepository;
import com.otel.rezervasyon.security.UserPrincipal;
import com.otel.rezervasyon.service.YonetimService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
@Tag(name = "5. Yonetim CRUD, Raporlar (SP3) ve Loglar")
public class YonetimController {

    private final YonetimService yonetimService;
    private final IslemLogRepository islemLogRepository;
    private final EpostaBildirimRepository bildirimRepository;

    public YonetimController(
            YonetimService yonetimService,
            IslemLogRepository islemLogRepository,
            EpostaBildirimRepository bildirimRepository) {
        this.yonetimService = yonetimService;
        this.islemLogRepository = islemLogRepository;
        this.bildirimRepository = bildirimRepository;
    }

    // --- Oda Tipi ---
    @GetMapping("/oda-tipleri")
    public List<OdaTipi> odaTipleri() { return yonetimService.odaTipleri(); }

    @PostMapping("/oda-tipleri")
    @ResponseStatus(HttpStatus.CREATED)
    public OdaTipi odaTipiEkle(@Valid @RequestBody OdaTipiRequest req) {
        return yonetimService.odaTipiKaydet(null, req);
    }

    @PutMapping("/oda-tipleri/{id}")
    public OdaTipi odaTipiGuncelle(@PathVariable Integer id, @Valid @RequestBody OdaTipiRequest req) {
        return yonetimService.odaTipiKaydet(id, req);
    }

    @DeleteMapping("/oda-tipleri/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void odaTipiSil(@PathVariable Integer id) { yonetimService.odaTipiSil(id); }

    // --- Oda ---
    @GetMapping("/odalar")
    public List<Oda> odalar() { return yonetimService.odalar(); }

    @PostMapping("/odalar")
    @ResponseStatus(HttpStatus.CREATED)
    public Oda odaEkle(@Valid @RequestBody OdaRequest req) {
        return yonetimService.odaKaydet(null, req);
    }

    @PutMapping("/odalar/{id}")
    public Oda odaGuncelle(@PathVariable Integer id, @Valid @RequestBody OdaRequest req) {
        return yonetimService.odaKaydet(id, req);
    }

    @DeleteMapping("/odalar/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void odaSil(@PathVariable Integer id) { yonetimService.odaSil(id); }

    // --- Sezon Fiyati ---
    @GetMapping("/sezon-fiyatlari")
    public List<SezonFiyati> sezonFiyatlari() { return yonetimService.sezonFiyatlari(); }

    @PostMapping("/sezon-fiyatlari")
    @ResponseStatus(HttpStatus.CREATED)
    public SezonFiyati sezonEkle(@Valid @RequestBody SezonFiyatiRequest req) {
        return yonetimService.sezonFiyatiKaydet(null, req);
    }

    @PutMapping("/sezon-fiyatlari/{id}")
    public SezonFiyati sezonGuncelle(@PathVariable Integer id, @Valid @RequestBody SezonFiyatiRequest req) {
        return yonetimService.sezonFiyatiKaydet(id, req);
    }

    @DeleteMapping("/sezon-fiyatlari/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void sezonSil(@PathVariable Integer id) { yonetimService.sezonFiyatiSil(id); }

    // --- Ek Hizmet ---
    @GetMapping("/ek-hizmetler")
    public List<EkHizmet> ekHizmetler() { return yonetimService.ekHizmetler(); }

    @PostMapping("/ek-hizmetler")
    @ResponseStatus(HttpStatus.CREATED)
    public EkHizmet ekHizmetEkle(@Valid @RequestBody EkHizmetRequest req) {
        return yonetimService.ekHizmetKaydet(null, req);
    }

    @PutMapping("/ek-hizmetler/{id}")
    public EkHizmet ekHizmetGuncelle(@PathVariable Integer id, @Valid @RequestBody EkHizmetRequest req) {
        return yonetimService.ekHizmetKaydet(id, req);
    }

    @DeleteMapping("/ek-hizmetler/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void ekHizmetSil(@PathVariable Integer id) { yonetimService.ekHizmetSil(id); }

    // --- Personel ---
    @GetMapping("/personel")
    public List<Personel> personeller() { return yonetimService.personeller(); }

    @PostMapping("/personel")
    @ResponseStatus(HttpStatus.CREATED)
    public Personel personelEkle(@Valid @RequestBody PersonelRequest req) {
        return yonetimService.personelKaydet(null, req);
    }

    @PutMapping("/personel/{id}")
    public Personel personelGuncelle(@PathVariable Integer id, @Valid @RequestBody PersonelRequest req) {
        return yonetimService.personelKaydet(id, req);
    }

    @DeleteMapping("/personel/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void personelSil(@PathVariable Integer id) { yonetimService.personelSil(id); }

    // --- Raporlar (SP 3 & View 3) ---
    @GetMapping("/raporlar/aylik")
    @Operation(summary = "SP3: sp_aylik_doluluk_gelir_raporu proseduru ile aylik doluluk ve gelir raporunu dondurur.")
    public Map<String, Object> aylikRapor(
            @RequestParam(required = false) Integer yil,
            @RequestParam(required = false) Integer ay) {
        LocalDate now = LocalDate.now();
        return yonetimService.aylikRapor(
                yil != null ? yil : now.getYear(),
                ay != null ? ay : now.getMonthValue()
        );
    }

    @GetMapping("/raporlar/son-12-ay")
    @Operation(summary = "Grafikler icin son 12 ayin SP3 doluluk ve gelir raporlarini dondurur.")
    public List<Map<String, Object>> son12Ay() {
        return yonetimService.son12AyRaporu();
    }

    @GetMapping("/raporlar/oda-tipi-gelir")
    @Operation(summary = "VIEW 3: vw_oda_tipi_gelir_ozeti gorunumunu dondurur.")
    public List<Map<String, Object>> odaTipiGelir() {
        return yonetimService.odaTipiGelirOzeti();
    }

    // --- IslemLog & EpostaBildirim ---
    @GetMapping("/loglar")
    @Operation(summary = "Trigger tarafindan doldurulan IslemLog kayitlarini listeler.")
    public List<IslemLog> loglar() {
        return islemLogRepository.findTop200ByOrderByTarihDescLogIdDesc();
    }

    @GetMapping("/bildirimler")
    @Operation(summary = "Tum e-posta bildirim kayitlarini listeler (Yonetici).")
    public List<EpostaBildirim> tumBildirimler() {
        return bildirimRepository.findTop100ByOrderByGonderimTarihiDesc();
    }

    @GetMapping("/bildirimler/benim")
    @Operation(summary = "Giris yapmis kullanicinin e-posta bildirimlerini listeler.")
    public List<EpostaBildirim> benimBildirimlerim(@AuthenticationPrincipal UserPrincipal principal) {
        return bildirimRepository.findByAliciEpostaIgnoreCaseOrderByGonderimTarihiDesc(principal.getUsername());
    }
}
