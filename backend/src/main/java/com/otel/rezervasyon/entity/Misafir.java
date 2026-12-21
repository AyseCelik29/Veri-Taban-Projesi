package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

@Entity
@Table(name = "misafir")
public class Misafir {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "misafir_id")
    private Integer misafirId;

    @OneToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "kullanici_id", nullable = false, unique = true)
    private Kullanici kullanici;

    @Column(name = "tc_kimlik", unique = true, length = 11)
    private String tcKimlik;

    @Column(name = "telefon", length = 25)
    private String telefon;

    @Column(name = "adres")
    private String adres;

    @Column(name = "dogum_tarihi")
    private LocalDate dogumTarihi;

    public Integer getMisafirId() { return misafirId; }
    public void setMisafirId(Integer misafirId) { this.misafirId = misafirId; }
    public Kullanici getKullanici() { return kullanici; }
    public void setKullanici(Kullanici kullanici) { this.kullanici = kullanici; }
    public String getTcKimlik() { return tcKimlik; }
    public void setTcKimlik(String tcKimlik) { this.tcKimlik = tcKimlik; }
    public String getTelefon() { return telefon; }
    public void setTelefon(String telefon) { this.telefon = telefon; }
    public String getAdres() { return adres; }
    public void setAdres(String adres) { this.adres = adres; }
    public LocalDate getDogumTarihi() { return dogumTarihi; }
    public void setDogumTarihi(LocalDate dogumTarihi) { this.dogumTarihi = dogumTarihi; }
}
