package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "epostabildirim")
public class EpostaBildirim {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "bildirim_id")
    private Integer bildirimId;

    @Column(name = "alici_eposta", nullable = false, length = 120)
    private String aliciEposta;

    @Column(name = "konu", nullable = false, length = 200)
    private String konu;

    @Column(name = "icerik", nullable = false)
    private String icerik;

    @Column(name = "durum", nullable = false, length = 20)
    private String durum = "KAYDEDILDI";

    @Column(name = "gonderim_tarihi", nullable = false)
    private LocalDateTime gonderimTarihi = LocalDateTime.now();

    public Integer getBildirimId() { return bildirimId; }
    public void setBildirimId(Integer bildirimId) { this.bildirimId = bildirimId; }
    public String getAliciEposta() { return aliciEposta; }
    public void setAliciEposta(String aliciEposta) { this.aliciEposta = aliciEposta; }
    public String getKonu() { return konu; }
    public void setKonu(String konu) { this.konu = konu; }
    public String getIcerik() { return icerik; }
    public void setIcerik(String icerik) { this.icerik = icerik; }
    public String getDurum() { return durum; }
    public void setDurum(String durum) { this.durum = durum; }
    public LocalDateTime getGonderimTarihi() { return gonderimTarihi; }
    public void setGonderimTarihi(LocalDateTime gonderimTarihi) { this.gonderimTarihi = gonderimTarihi; }
}
