package com.otel.rezervasyon.dto;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.LocalDate;

public class ApiDtos {

    public record LoginRequest(
            @NotBlank @Email String ePosta,
            @NotBlank String sifre
    ) {}

    public record RegisterRequest(
            @NotBlank String ad,
            @NotBlank String soyad,
            @NotBlank @Email String ePosta,
            @NotBlank @Size(min = 6, message = "Sifre en az 6 karakter olmali") String sifre,
            String tcKimlik,
            String telefon,
            String adres,
            LocalDate dogumTarihi
    ) {}

    public record AuthResponse(
            String token,
            Integer kullaniciId,
            Integer misafirId,
            Integer personelId,
            String adSoyad,
            String ePosta,
            String rol
    ) {}

    public record RezervasyonRequest(
            Integer misafirId,
            @NotNull Integer odaId,
            @NotNull LocalDate girisTarihi,
            @NotNull LocalDate cikisTarihi,
            @Min(1) Integer kisiSayisi,
            String notlar
    ) {}

    public record CheckInRequest(
            @NotNull Integer rezervasyonId
    ) {}

    public record CheckOutRequest(
            @NotBlank String odemeTipi,
            String aciklama,
            Boolean simulateError
    ) {}

    public record KonaklamaHizmetiRequest(
            @NotNull Integer ekHizmetId,
            @NotNull @Min(1) Integer adet
    ) {}

    public record OdemeRequest(
            @NotNull Integer konaklamaId,
            @NotNull @DecimalMin("0.01") BigDecimal tutar,
            @NotBlank String odemeTipi,
            String aciklama
    ) {}

    public record OdaRequest(
            @NotBlank String odaNumarasi,
            @NotNull Integer odaTipiId,
            @NotNull @Min(0) Integer kat,
            String durum
    ) {}

    public record OdaTipiRequest(
            @NotBlank String tipAdi,
            @NotNull @Min(1) Integer kapasite,
            String aciklama
    ) {}

    public record SezonFiyatiRequest(
            @NotNull Integer odaTipiId,
            @NotBlank String sezonAdi,
            @NotNull LocalDate baslangicTarihi,
            @NotNull LocalDate bitisTarihi,
            @NotNull @DecimalMin("0.01") BigDecimal fiyat
    ) {}

    public record EkHizmetRequest(
            @NotBlank String hizmetAdi,
            String aciklama,
            @NotNull @DecimalMin("0.00") BigDecimal birimFiyat,
            Boolean aktif
    ) {}

    public record PersonelRequest(
            @NotBlank String ad,
            @NotBlank String soyad,
            @NotBlank @Email String ePosta,
            String sifre,
            @NotBlank String rol,
            @NotBlank String unvan,
            @NotBlank String departman,
            BigDecimal maas,
            LocalDate iseBaslamaTarihi
    ) {}

    public record TemizlikRequest(
            @NotNull Integer odaId,
            @NotNull Integer personelId,
            @NotBlank String durum,
            String notlar
    ) {}
}
