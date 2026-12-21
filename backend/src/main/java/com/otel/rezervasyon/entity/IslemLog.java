package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "islemlog")
public class IslemLog {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "log_id")
    private Integer logId;

    @Column(name = "kayit_id")
    private Integer kayitId;

    @Column(name = "tablo_adi", nullable = false, length = 50)
    private String tabloAdi;

    @Column(name = "islem_tipi", nullable = false, length = 20)
    private String islemTipi;

    @Column(name = "aciklama", nullable = false)
    private String aciklama;

    @Column(name = "tarih", nullable = false)
    private LocalDateTime tarih = LocalDateTime.now();

    public Integer getLogId() { return logId; }
    public void setLogId(Integer logId) { this.logId = logId; }
    public Integer getKayitId() { return kayitId; }
    public void setKayitId(Integer kayitId) { this.kayitId = kayitId; }
    public String getTabloAdi() { return tabloAdi; }
    public void setTabloAdi(String tabloAdi) { this.tabloAdi = tabloAdi; }
    public String getIslemTipi() { return islemTipi; }
    public void setIslemTipi(String islemTipi) { this.islemTipi = islemTipi; }
    public String getAciklama() { return aciklama; }
    public void setAciklama(String aciklama) { this.aciklama = aciklama; }
    public LocalDateTime getTarih() { return tarih; }
    public void setTarih(LocalDateTime tarih) { this.tarih = tarih; }
}
