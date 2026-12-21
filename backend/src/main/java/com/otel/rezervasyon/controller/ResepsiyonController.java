package com.otel.rezervasyon.controller;

import com.otel.rezervasyon.dto.ApiDtos.TemizlikRequest;
import com.otel.rezervasyon.entity.Misafir;
import com.otel.rezervasyon.entity.TemizlikKaydi;
import com.otel.rezervasyon.repository.MisafirRepository;
import com.otel.rezervasyon.repository.StoredProcedureRepository;
import com.otel.rezervasyon.service.YonetimService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
@Tag(name = "4. Resepsiyon View'lari ve Temizlik")
public class ResepsiyonController {

    private final StoredProcedureRepository spRepository;
    private final MisafirRepository misafirRepository;
    private final YonetimService yonetimService;

    public ResepsiyonController(
            StoredProcedureRepository spRepository,
            MisafirRepository misafirRepository,
            YonetimService yonetimService) {
        this.spRepository = spRepository;
        this.misafirRepository = misafirRepository;
        this.yonetimService = yonetimService;
    }

    @GetMapping("/resepsiyon/bugun-giris-cikis")
    @Operation(summary = "VIEW 1: vw_bugun_giris_cikis_misafirler gorunumunu dondurur.")
    public List<Map<String, Object>> bugunGirisCikis() {
        return spRepository.getBugunGirisCikisView();
    }

    @GetMapping("/resepsiyon/oda-durumlari")
    @Operation(summary = "VIEW 2: vw_oda_durum_son_temizlik gorunumunu dondurur.")
    public List<Map<String, Object>> odaDurumlari() {
        return spRepository.getOdaDurumSonTemizlikView();
    }

    @GetMapping("/misafirler")
    @Operation(summary = "Tum misafirleri listeler.")
    public List<Misafir> misafirler() {
        return misafirRepository.findAll();
    }

    @GetMapping("/temizlik")
    @Operation(summary = "Tum temizlik kayitlarini listeler.")
    public List<TemizlikKaydi> temizlikKayitlari() {
        return yonetimService.temizlikKayitlari();
    }

    @PostMapping("/temizlik")
    @ResponseStatus(HttpStatus.CREATED)
    @Operation(summary = "Temizlik kaydi olusturur. TAMAMLANDI ise trigger TEMIZLIKTE odayi BOS yapar.")
    public TemizlikKaydi temizlikKaydet(@Valid @RequestBody TemizlikRequest req) {
        return yonetimService.temizlikKaydet(req);
    }
}
