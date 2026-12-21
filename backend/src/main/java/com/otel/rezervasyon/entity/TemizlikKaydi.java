package com.otel.rezervasyon.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "temizlikkaydi")
public class TemizlikKaydi {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "temizlik_kaydi_id")
    private Integer temizlikKaydiId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "oda_id", nullable = false)
    private Oda oda;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "personel_id", nullable = false)
    private Personel personel;

    @Column(name = "temizlik_tarihi", nullable = false)
    private LocalDateTime temizlikTarihi = LocalDateTime.now();

    @Column(name = "durum", nullable = false, length = 20)
    private String durum = "PLANLANDI";

    @Column(name = "notlar")
    private String notlar;

    public Integer getTemizlikKaydiId() { return temizlikKaydiId; }
    public void setTemizlikKaydiId(Integer temizlikKaydiId) { this.temizlikKaydiId = temizlikKaydiId; }
    public Oda getOda() { return oda; }
    public void setOda(Oda oda) { this.oda = oda; }
    public Personel getPersonel() { return personel; }
    public void setPersonel(Personel personel) { this.personel = personel; }
    public LocalDateTime getTemizlikTarihi() { return temizlikTarihi; }
    public void setTemizlikTarihi(LocalDateTime temizlikTarihi) { this.temizlikTarihi = temizlikTarihi; }
    public String getDurum() { return durum; }
    public void setDurum(String durum) { this.durum = durum; }
    public String getNotlar() { return notlar; }
    public void setNotlar(String notlar) { this.notlar = notlar; }
}
