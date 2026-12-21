package com.otel.rezervasyon.controller;

import com.otel.rezervasyon.dto.ApiDtos.RezervasyonRequest;
import com.otel.rezervasyon.entity.Rezervasyon;
import com.otel.rezervasyon.security.UserPrincipal;
import com.otel.rezervasyon.service.RezervasyonService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
@Tag(name = "2. Bos Oda Arama ve Rezervasyon")
public class RezervasyonController {

    private final RezervasyonService rezervasyonService;

    public RezervasyonController(RezervasyonService rezervasyonService) {
        this.rezervasyonService = rezervasyonService;
    }

    @GetMapping("/odalar/musait")
    @Operation(summary = "SP1: sp_musait_odalari_getir proseduru ile bos odalari ve sezon fiyat toplamini listeler.")
    public List<Map<String, Object>> musaitOdalar(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate girisTarihi,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate cikisTarihi,
            @RequestParam(required = false) Integer odaTipiId) {
        return rezervasyonService.musaitOdalariAra(girisTarihi, cikisTarihi, odaTipiId);
    }

    @GetMapping("/rezervasyonlar")
    @Operation(summary = "Tum rezervasyonlari listeler (Resepsiyon / Yonetici).")
    public List<Rezervasyon> tumRezervasyonlar() {
        return rezervasyonService.tumRezervasyonlar();
    }

    @GetMapping("/rezervasyonlar/benim")
    @Operation(summary = "Giris yapmis misafirin kendi rezervasyonlarini listeler.")
    public List<Rezervasyon> benimRezervasyonlarim(@AuthenticationPrincipal UserPrincipal principal) {
        return rezervasyonService.benimRezervasyonlarim(principal);
    }

    @PostMapping("/rezervasyonlar")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Rezervasyon olusturur. Cakisan tarihler veritabani TRIGGER'i (23505) ile engellenir.")
    public Rezervasyon olustur(
            @Valid @RequestBody RezervasyonRequest req,
            @AuthenticationPrincipal UserPrincipal principal) {
        return rezervasyonService.olustur(req, principal);
    }

    @PutMapping("/rezervasyonlar/{id}/iptal")
    @Operation(summary = "Rezervasyonu iptal eder (IslemLog trigger tarafindan guncellenir).")
    public Rezervasyon iptalEt(@PathVariable Integer id, @AuthenticationPrincipal UserPrincipal principal) {
        return rezervasyonService.iptalEt(id, principal);
    }

    @DeleteMapping("/rezervasyonlar/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @Operation(summary = "Rezervasyonu siler (Resepsiyon / Yonetici).")
    public void sil(@PathVariable Integer id) {
        rezervasyonService.sil(id);
    }
}
