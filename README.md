# Otel Rezervasyon ve Konaklama Yönetim Sistemi

Bir otelin oda, oda tipi, sezon fiyatı, misafir, rezervasyon, konaklama, ödeme, ek hizmet, temizlik ve personel süreçlerini yöneten **PostgreSQL + Spring Boot (Java 21) + JWT + Web Arayüzü** projesidir.

## Proje Ekibi
- **Proje Başkanı:** 455118 Ayşe Çelik
- **Proje Üyesi:** 455096 Elif Sudem Kurt
- **Ders Yürütücüsü:** Arş. Gör. Dr. Hakan Aydın
- **Ders:** Veritabanı ve Yönetimi

---

## Kullanılan Teknolojiler
- **Veritabanı:** PostgreSQL 18 (14 tablo, 3NF, 5 Trigger, 4 Stored Procedure, 3 View, performans indeksleri)
- **Backend:** Spring Boot 3.4 (Java 21), Katmanlı Mimari (`entity`, `repository`, `service`, `controller`), Spring Data JPA + JDBC (`CALL sp_...`, `SELECT * FROM vw_...`)
- **Güvenlik:** JWT (JSON Web Token) + BCrypt + Rol Bazlı Yetkilendirme (`MISAFIR`, `RESEPSIYON`, `YONETICI`)
- **API Dokümantasyon:** Swagger / OpenAPI 3 (`/swagger-ui.html`) + Postman Koleksiyonu (`docs/Otel_Rezervasyon_API.postman_collection.json`)
- **Frontend:** HTML5, CSS3, Vanilla JavaScript, Canvas Grafikleri (CDN bağımsız, tek sunucudan servis edilir)

---

## Klasör Düzeni
```text
├── database/
│   ├── 01_schema.sql              # 14 tablo (13 zorunlu + EpostaBildirim)
│   ├── 02_indexes.sql             # Zorunlu ve yardımcı indeksler
│   ├── 03_triggers.sql            # 5 Trigger (çakışma, oda durumu, log, temizlik, sezon)
│   ├── 04_procedures_views.sql    # 4 Stored Procedure + 3 View
│   ├── 05_seed_data.sql           # 24 oda, 55 misafir, 236 rezervasyon, 3 yıllık sezon
│   ├── 06_benchmark_indexes.sql   # İndeksli / indekssiz EXPLAIN ANALYZE testi
│   └── full_setup.sql             # Tüm kurulum tek betikte (01-05 birleşik)
├── backend/                       # Spring Boot REST API (katmanlı mimari)
│   ├── pom.xml
│   └── src/main/java/com/otel/rezervasyon/
│       ├── config/                # Security, OpenAPI, DataInitializer
│       ├── controller/            # REST Controller'lar
│       ├── dto/                   # Request/Response record DTO'ları
│       ├── entity/                # JPA Entity'leri
│       ├── exception/             # GlobalExceptionHandler (23505 -> 409 Conflict)
│       ├── repository/            # JPA + StoredProcedureRepository (JDBC)
│       ├── security/              # JWT Service & Auth Filter
│       └── service/               # İş kuralları & @Transactional check-out
├── frontend/                      # Web arayüzü (Spring Boot üzerinden sunulur)
│   ├── index.html
│   ├── css/style.css
│   └── js/{api.js,charts.js,app.js}
├── docs/
│   ├── PROJE_RAPORU.md            # ER diyagramı (Mermaid), 3NF, test senaryoları
│   ├── DEMO_VIDEO_SENARYOSU.md    # YouTube tanıtım videosu akışı
│   └── Otel_Rezervasyon_API.postman_collection.json
└── setup_db.bat                   # Tek tık PostgreSQL kurulum betiği (Windows)
```

---

## Kurulum ve Çalıştırma

### 1. PostgreSQL Veritabanını Kurun
**Otomatik (Windows):**
1. PostgreSQL 18 servisinin çalıştığından emin olun.
2. `setup_db.bat` dosyasını çalıştırın ve PostgreSQL şifrenizi girin.

**Manuel (`pgAdmin` / `psql`):**
```sql
CREATE DATABASE otel_rezervasyon_db WITH ENCODING 'UTF8';
```
Ardından `otel_rezervasyon_db` veritabanında `database/full_setup.sql` dosyasını çalıştırın.

### 2. Backend + Frontend'i Başlatın
`backend/src/main/resources/application.properties` dosyasındaki `spring.datasource.password` bilgisini (veya `DB_PASSWORD` ortam değişkenini) kendi PostgreSQL şifrenize göre ayarlayın:

```powershell
cd backend
$env:DB_PASSWORD="sizin_postgres_sifreniz"
mvn spring-boot:run
```
*(Maven yüklü değilse VS Code "Maven for Java" eklentisi veya IntelliJ IDEA ile `backend/pom.xml` dosyasını açıp `OtelRezervasyonApplication` sınıfını doğrudan çalıştırabilirsiniz.)*

### 3. Uygulamayı Açın
- **Web Arayüzü:** `http://localhost:8080`
- **Swagger API Dokümantasyonu:** `http://localhost:8080/swagger-ui.html`

---

## Hazır Demo Hesapları (Şifre: `123456`)
| Rol | E-posta | Yetki |
|-----|---------|-------|
| **Yönetici** | `yonetici@otel.com` | Tüm CRUD, raporlar/grafikler (SP3), `IslemLog`, e-posta bildirimleri |
| **Resepsiyon** | `resepsiyon@otel.com` | Bugün giriş/çıkış (View 1), oda durumları (View 2), check-in, check-out (ROLLBACK testi), ek hizmet, ödeme, temizlik |
| **Misafir** | `misafir@otel.com` | Müsait oda arama (SP1), rezervasyon/iptal, geçmiş konaklamalar, e-posta bildirimleri |

---

## Kritik İş Kuralları ve Ek Puan Özellikleri
- **Çakışan Rezervasyon Engeli:** `trg_rezervasyon_cakisma_kontrol` (PostgreSQL `ERRCODE = 23505` → API HTTP `409 Conflict`).
- **Sezon Fiyatı Hesabı:** Her gecenin `SezonFiyati` değeri `generate_series` ile toplanır (`sp_musait_odalari_getir` & `sp_konaklama_toplam_tutar_hesapla`).
- **Check-out Transaction & Rollback:** Tek `@Transactional` blokta toplam tutar + konaklama kapatma + ödeme kaydı + oda durum trigger'ı. Arayüzdeki **"ROLLBACK Testi"** kutucuğu ile geri alma canlı gösterilebilir.
- **Ek Puanlar:**
  - **Raporların Grafikle Gösterimi:** Son 12 aylık doluluk oranı çizgi grafiği, gelir sütun grafiği ve oda tipi gelir dağılımı grafiği.
  - **E-posta Bildirimi:** Kayıt, rezervasyon onay/iptal, check-in ve check-out bildirimleri `EpostaBildirim` tablosuna kaydedilir ve `APP_MAIL_ENABLED=true` ile gerçek SMTP üzerinden gönderilir.
