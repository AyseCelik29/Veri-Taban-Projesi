package com.otel.rezervasyon.controller;

import com.otel.rezervasyon.dto.ApiDtos.*;
import com.otel.rezervasyon.entity.Konaklama;
import com.otel.rezervasyon.entity.Odeme;
import com.otel.rezervasyon.security.UserPrincipal;
import com.otel.rezervasyon.service.KonaklamaService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
@Tag(name = "3. Konaklama, Check-in/Check-out (Transaction) ve Odeme")
public class KonaklamaController {

    private final KonaklamaService konaklamaService;

    public KonaklamaController(KonaklamaService konaklamaService) {
        this.konaklamaService = konaklamaService;
    }

    @GetMapping("/konaklamalar")
    @Operation(summary = "Tum konaklamalari listeler (opsiyonel durum filtresi: AKTIF/TAMAMLANDI).")
    public List<Konaklama> tumKonaklamalar(@RequestParam(required = false) String durum) {
        return konaklamaService.tumKonaklamalar(durum);
    }

    @GetMapping("/konaklamalar/benim")
    @Operation(summary = "Giris yapmis misafirin gecmis ve aktif konaklamalarini listeler.")
    public List<Konaklama> benimKonaklamalarim(@AuthenticationPrincipal UserPrincipal principal) {
        return konaklamaService.benimKonaklamalarim(principal);
    }

    @GetMapping("/konaklamalar/{id}")
    @Operation(summary = "SP2: Konaklama detayi ve sp_konaklama_toplam_tutar_hesapla sonucunu dondurur.")
    public Map<String, Object> detay(@PathVariable Integer id) {
        return konaklamaService.detay(id);
    }

    @PostMapping("/konaklamalar/checkin")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Check-in yapar. Trigger otomatik olarak oda durumunu DOLU yapar.")
    public Konaklama checkIn(@Valid @RequestBody CheckInRequest req) {
        return konaklamaService.checkIn(req.rezervasyonId());
    }

    @PostMapping("/konaklamalar/{id}/hizmetler")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Konaklamaya ek hizmet ekler ve SP2 ile toplam tutari gunceller.")
    public Map<String, Object> hizmetEkle(@PathVariable Integer id, @Valid @RequestBody KonaklamaHizmetiRequest req) {
        return konaklamaService.hizmetEkle(id, req);
    }

    @PostMapping("/konaklamalar/{id}/checkout")
    @Operation(summary = "Tek TRANSACTION icinde check-out: toplam tutar + konaklama kapatma + odeme. simulateError=true ile ROLLBACK test edilir.")
    public Map<String, Object> checkOut(@PathVariable Integer id, @Valid @RequestBody CheckOutRequest req) {
        return konaklamaService.checkOut(id, req);
    }

    @GetMapping("/odemeler")
    @Operation(summary = "Tum odeme kayitlarini listeler.")
    public List<Odeme> tumOdemeler() {
        return konaklamaService.tumOdemeler();
    }

    @PostMapping("/odemeler")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Ara odeme kaydeder (trg_odeme_log otomatik IslemLog yazar).")
    public Odeme odemeEkle(@Valid @RequestBody OdemeRequest req) {
        return konaklamaService.odemeEkle(req);
    }
}
