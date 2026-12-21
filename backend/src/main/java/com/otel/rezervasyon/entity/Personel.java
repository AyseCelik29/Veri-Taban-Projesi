package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "personel")
public class Personel {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "personel_id")
    private Integer personelId;

    @OneToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "kullanici_id", nullable = false, unique = true)
    private Kullanici kullanici;

    @Column(name = "unvan", nullable = false, length = 60)
    private String unvan;

    @Column(name = "departman", nullable = false, length = 60)
    private String departman;

    @Column(name = "maas", precision = 12, scale = 2)
    private BigDecimal maas;

    @Column(name = "ise_baslama_tarihi", nullable = false)
    private LocalDate iseBaslamaTarihi = LocalDate.now();

    public Integer getPersonelId() { return personelId; }
    public void setPersonelId(Integer personelId) { this.personelId = personelId; }
    public Kullanici getKullanici() { return kullanici; }
    public void setKullanici(Kullanici kullanici) { this.kullanici = kullanici; }
    public String getUnvan() { return unvan; }
    public void setUnvan(String unvan) { this.unvan = unvan; }
    public String getDepartman() { return departman; }
    public void setDepartman(String departman) { this.departman = departman; }
    public BigDecimal getMaas() { return maas; }
    public void setMaas(BigDecimal maas) { this.maas = maas; }
    public LocalDate getIseBaslamaTarihi() { return iseBaslamaTarihi; }
    public void setIseBaslamaTarihi(LocalDate iseBaslamaTarihi) { this.iseBaslamaTarihi = iseBaslamaTarihi; }
}
